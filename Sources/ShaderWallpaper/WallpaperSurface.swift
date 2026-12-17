import AppKit
import MetalKit

extension NSScreen {
    /// Stable across reboots and re-plugging, unlike the screen's index or frame.
    var displayUUID: String {
        let number = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        let id = CGDirectDisplayID(number?.uint32Value ?? 0)
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return "display-\(id)" }
        return CFUUIDCreateString(nil, uuid) as String
    }
}

final class WallpaperWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class WallpaperView: MTKView {
    /// Fraction of native pixel resolution to render at (lower = cheaper).
    var renderScale: CGFloat = 1 {
        didSet { needsLayout = true }
    }

    override func layout() {
        super.layout()
        let scale = (window?.backingScaleFactor ?? 2) * renderScale
        drawableSize = CGSize(width: max(1, bounds.width * scale), height: max(1, bounds.height * scale))
    }
}

/// One desktop-level window + Metal view + renderer per screen.
final class WallpaperSurface {
    let window: WallpaperWindow
    let view: WallpaperView
    let renderer: Renderer
    let displayUUID: String
    let displayName: String
    var shaderName: String?
    private var occlusionObserver: NSObjectProtocol?

    init?(screen: NSScreen, device: MTLDevice, renderScale: CGFloat, fps: Int) {
        displayUUID = screen.displayUUID
        displayName = screen.localizedName
        window = WallpaperWindow(
            contentRect: CGRect(origin: .zero, size: screen.frame.size),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        // With `screen:` the init rect is screen-relative, which doubles the offset of non-primary
        // screens; position explicitly in global coordinates instead.
        window.setFrame(screen.frame, display: false)
        window.isReleasedWhenClosed = false
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.ignoresMouseEvents = true
        window.hasShadow = false
        window.isOpaque = true
        window.backgroundColor = .black

        view = WallpaperView(frame: CGRect(origin: .zero, size: screen.frame.size), device: device)
        view.autoResizeDrawable = false
        view.autoresizingMask = [.width, .height]
        view.preferredFramesPerSecond = fps
        view.renderScale = renderScale

        guard let renderer = Renderer(device: device, view: view, screen: screen) else { return nil }
        self.renderer = renderer
        view.delegate = renderer
        window.contentView = view
        window.orderFront(nil)

        // Fully covered or hidden desktop: stop drawing.
        occlusionObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.view.isPaused = !self.window.occlusionState.contains(.visible)
        }
    }

    func setVisible(_ visible: Bool) {
        if visible { window.orderFront(nil) } else { window.orderOut(nil) }
    }

    func close() {
        if let occlusionObserver { NotificationCenter.default.removeObserver(occlusionObserver) }
        view.isPaused = true
        view.delegate = nil
        window.orderOut(nil)
        window.contentView = nil
    }
}
