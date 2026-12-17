import AppKit
import Metal
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let scales: [(String, CGFloat)] = [("100%", 1), ("75%", 0.75), ("50%", 0.5)]
    private static let frameRates = [60, 30, 15]

    private struct Compiled {
        var library: MTLLibrary?
        var stamp: Date?
    }

    private let defaults = UserDefaults.standard
    private var device: MTLDevice!
    private var surfaces: [WallpaperSurface] = []
    /// Compiled library per shader name, shared by every display using it.
    private var compiled: [String: Compiled] = [:]
    private var errors: [String: String] = [:]
    private var wallpaperVisible = true
    private var statusItem: NSStatusItem!

    // MARK: Settings

    /// Shader for displays without their own choice.
    private var defaultShader: String? {
        get { defaults.string(forKey: "shader") }
        set { defaults.set(newValue, forKey: "shader") }
    }
    private func shaderOverride(for uuid: String) -> String? {
        defaults.string(forKey: "shader.\(uuid)")
    }
    private func setShaderOverride(_ name: String?, for uuid: String) {
        defaults.set(name, forKey: "shader.\(uuid)")
    }
    private var renderScale: CGFloat {
        get { defaults.object(forKey: "renderScale") as? CGFloat ?? 1 }
        set { defaults.set(newValue, forKey: "renderScale") }
    }
    private var fps: Int {
        get { defaults.object(forKey: "fps") as? Int ?? 60 }
        set { defaults.set(newValue, forKey: "fps") }
    }

    // MARK: Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let device = MTLCreateSystemDefaultDevice() else {
            fputs("Metal is not supported on this machine\n", stderr)
            NSApp.terminate(nil)
            return
        }
        self.device = device
        ShaderStore.seedIfNeeded()
        setupStatusItem()
        rebuildSurfaces()

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil
        )
        // File edits don't reliably fire directory events (in-place writes), so poll mtime.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.reloadEditedShaders() }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
    }

    @objc private func screensChanged() {
        rebuildSurfaces()
    }

    private func rebuildSurfaces() {
        surfaces.forEach { $0.close() }
        surfaces = NSScreen.screens.compactMap {
            WallpaperSurface(screen: $0, device: device, renderScale: renderScale, fps: fps)
        }
        surfaces.forEach(applyShader)
        if !wallpaperVisible { surfaces.forEach { $0.setVisible(false) } }
    }

    // MARK: Shader loading

    /// Override for this display, else the default, else whatever exists. Unknown names fall through.
    private func resolveShader(for surface: WallpaperSurface, in files: [ShaderFile]) -> ShaderFile? {
        let wanted = [shaderOverride(for: surface.displayUUID), defaultShader]
        for name in wanted {
            if let file = files.first(where: { $0.name == name }) { return file }
        }
        return files.first
    }

    private func applyShader(to surface: WallpaperSurface) {
        guard let file = resolveShader(for: surface, in: ShaderStore.list()) else {
            errors[""] = "No .metal files in \(ShaderStore.directory.path)"
            return
        }
        errors[""] = nil
        surface.shaderName = file.name
        if compiled[file.name] == nil { compile(file) }
        if let library = compiled[file.name]?.library {
            do { try surface.renderer.use(library) } catch { report(error, for: file) }
        }
    }

    /// Compiles and caches `file`. A failed compile keeps the previous library running.
    private func compile(_ file: ShaderFile) {
        var entry = compiled[file.name] ?? Compiled()
        entry.stamp = file.modified
        do {
            entry.library = try ShaderStore.compile(file, device: device)
            errors[file.name] = nil
        } catch {
            report(error, for: file)
        }
        compiled[file.name] = entry
    }

    private func report(_ error: Error, for file: ShaderFile) {
        errors[file.name] = error.localizedDescription
        fputs("\(file.name): \(error.localizedDescription)\n", stderr)
    }

    private func reloadEditedShaders() {
        let inUse = Set(surfaces.compactMap(\.shaderName))
        for file in ShaderStore.list() where inUse.contains(file.name) {
            guard let stamp = file.modified, stamp != compiled[file.name]?.stamp else { continue }
            compile(file)
            surfaces.filter { $0.shaderName == file.name }.forEach(applyShader)
        }
    }

    // MARK: Menu

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "waveform.circle.fill", accessibilityDescription: "Shader Wallpaper")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    /// Rebuilt on every open so new/removed shader files and displays show up without a restart.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let files = ShaderStore.list()

        for (name, message) in errors.sorted(by: { $0.key < $1.key }) {
            let lines = message.split(separator: "\n")
            let first = lines.first { $0.contains("error:") } ?? lines.first ?? ""
            let prefix = name.isEmpty ? "" : "\(name): "
            let item = NSMenuItem(title: "Error: \(prefix)\(first.prefix(90))", action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }
        if !errors.isEmpty { menu.addItem(.separator()) }

        // Top-level groups apply to every display.
        let groups = ShaderStore.grouped(files)
        for group in groups {
            menu.addItem(groupItem(
                group.name, group.files,
                action: #selector(selectShaderForAll(_:)),
                isSelected: { file in self.surfaces.allSatisfy { $0.shaderName == file.name } },
                represented: { $0.name }
            ))
        }

        if surfaces.count > 1 {
            menu.addItem(.separator())
            for surface in surfaces {
                let parent = NSMenuItem(title: "\(surface.displayName): \(surface.shaderName ?? "-")", action: nil, keyEquivalent: "")
                let sub = NSMenu()
                for group in groups {
                    sub.addItem(groupItem(
                        group.name, group.files,
                        action: #selector(selectShaderForDisplay(_:)),
                        isSelected: { surface.shaderName == $0.name },
                        represented: { [surface.displayUUID, $0.name] }
                    ))
                }
                parent.submenu = sub
                menu.addItem(parent)
            }
        }
        menu.addItem(.separator())

        menu.addItem(item("New Shader…", #selector(newShader), key: "n"))
        menu.addItem(item("Open Shaders Folder", #selector(openFolder), key: "o"))
        menu.addItem(item("Reload Shaders", #selector(reloadNow), key: "r"))
        menu.addItem(.separator())

        menu.addItem(item(wallpaperVisible ? "Hide Wallpaper" : "Show Wallpaper", #selector(toggleVisible), key: "h"))
        menu.addItem(submenu("Resolution", Self.scales.map { ($0.0, $0.1, #selector(selectScale(_:)), renderScale == $0.1) }))
        menu.addItem(submenu("Frame Rate", Self.frameRates.map { ("\($0) fps", $0, #selector(selectFPS(_:)), fps == $0) }))

        let login = item("Launch at Login", #selector(toggleLogin), key: "")
        if Bundle.main.bundleURL.pathExtension == "app" {
            login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        } else {
            login.title = "Launch at Login (needs the .app build)"
            login.isEnabled = false
        }
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(item("Quit", #selector(quit), key: "q"))
    }

    /// Submenu for one shader group; the group itself is checked when it holds the selected shader.
    private func groupItem(
        _ title: String, _ files: [ShaderFile], action: Selector,
        isSelected: (ShaderFile) -> Bool, represented: (ShaderFile) -> Any
    ) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for file in files {
            let entry = NSMenuItem(title: file.name, action: action, keyEquivalent: "")
            entry.target = self
            entry.representedObject = represented(file)
            if isSelected(file) {
                entry.state = .on
                parent.state = .on
            }
            sub.addItem(entry)
        }
        parent.submenu = sub
        return parent
    }

    private func item(_ title: String, _ action: Selector, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private func submenu(_ title: String, _ entries: [(String, any Equatable, Selector, Bool)]) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu()
        for (label, value, action, selected) in entries {
            let entry = NSMenuItem(title: label, action: action, keyEquivalent: "")
            entry.target = self
            entry.representedObject = value
            entry.state = selected ? .on : .off
            menu.addItem(entry)
        }
        parent.submenu = menu
        return parent
    }

    // MARK: Actions

    private func selectForAll(_ name: String) {
        defaultShader = name
        for surface in surfaces { setShaderOverride(nil, for: surface.displayUUID) }
        surfaces.forEach(applyShader)
    }

    @objc private func selectShaderForAll(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        selectForAll(name)
    }

    @objc private func selectShaderForDisplay(_ sender: NSMenuItem) {
        guard let pair = sender.representedObject as? [String], pair.count == 2,
              let surface = surfaces.first(where: { $0.displayUUID == pair[0] }) else { return }
        setShaderOverride(pair[1], for: pair[0])
        applyShader(to: surface)
    }

    @objc private func newShader() {
        do {
            let file = try ShaderStore.createFromTemplate()
            selectForAll(file.name)
            NSWorkspace.shared.open(file.url)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    @objc private func selectScale(_ sender: NSMenuItem) {
        guard let scale = sender.representedObject as? CGFloat else { return }
        renderScale = scale
        surfaces.forEach { $0.view.renderScale = scale }
    }

    @objc private func selectFPS(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? Int else { return }
        fps = value
        surfaces.forEach { $0.view.preferredFramesPerSecond = value }
    }

    @objc private func toggleVisible() {
        wallpaperVisible.toggle()
        surfaces.forEach { $0.setVisible(wallpaperVisible) }
    }

    @objc private func reloadNow() {
        compiled.removeAll()
        errors.removeAll()
        surfaces.forEach(applyShader)
    }

    @objc private func openFolder() {
        NSWorkspace.shared.open(ShaderStore.directory)
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
