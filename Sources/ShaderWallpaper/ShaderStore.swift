import Foundation
import Metal

struct ShaderFile: Equatable {
    let name: String
    let url: URL
    /// Menu group: a `// group: Name` header comment wins, then the bundled catalog, else "Custom".
    let group: String

    var modified: Date? {
        try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }
}

/// User shaders live in `~/Library/Application Support/ShaderWallpaper/Shaders/*.metal`.
/// They are compiled at runtime from source, so no Xcode / Metal toolchain is needed.
enum ShaderStore {
    static let directory = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("ShaderWallpaper/Shaders", isDirectory: true)

    /// Inside the `.app` the SwiftPM resource bundle is copied to Contents/Resources;
    /// under `swift run` it is found through `Bundle.module`.
    private static var bundledShaders: URL? {
        if let bundleURL = Bundle.main.url(forResource: "ShaderWallpaper_ShaderWallpaper", withExtension: "bundle") {
            return Bundle(url: bundleURL)?.url(forResource: "Shaders", withExtension: nil)
        }
        return Bundle.module.url(forResource: "Shaders", withExtension: nil)
    }

    private static let seededKey = "seededShaders"

    /// Copies each bundled example once. New examples in an app update appear automatically,
    /// while ones you deleted or edited are never restored or overwritten.
    static func seedIfNeeded() {
        let fm = FileManager.default
        guard let bundled = bundledShaders,
              let files = try? fm.contentsOfDirectory(at: bundled, includingPropertiesForKeys: nil)
        else { return }
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)

        var seeded = Set(UserDefaults.standard.stringArray(forKey: seededKey) ?? [])
        for file in files where file.pathExtension == "metal" && !seeded.contains(file.lastPathComponent) {
            let destination = directory.appendingPathComponent(file.lastPathComponent)
            if !fm.fileExists(atPath: destination.path) {
                try? fm.copyItem(at: file, to: destination)
            }
            seeded.insert(file.lastPathComponent)
        }
        UserDefaults.standard.set(Array(seeded), forKey: seededKey)
    }

    static func list() -> [ShaderFile] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return urls
            .filter { $0.pathExtension == "metal" }
            .map { url -> ShaderFile in
                let name = url.deletingPathExtension().lastPathComponent
                return ShaderFile(name: name, url: url, group: bundledGroups[name] ?? headerGroup(of: url) ?? customGroup)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static let customGroup = "Custom"

    /// Groups of the bundled shaders, in menu order. Shaders outside it use a `// group:` header or "Custom".
    private static let bundledGroupOrder: [(name: String, shaders: [String])] = [
        ("SumUp", ["SumUp Logomark", "SumUp Orbit", "SumUp Tiles", "SumUp Mosaic", "SumUp Pulse", "SumUp Mark Drift"]),
        ("Space & Nature", ["Aurora", "Warp Speed", "Black Hole", "Heavenly", "Waves", "Fireflies"]),
        ("Tunnels & 3D", ["Tunnel", "Neon Tunnel Run", "Multi Box", "Synthwave", "Digital Rain"]),
        ("Patterns & Fractals", ["Julia", "Kaleidoscope", "Domain Warp", "Marbles", "Tiles", "Neon Voronoi", "Balatro", "Hex Pulse", "Topography"]),
        ("Fluid & Glow", ["Lava Lamp", "Plasma", "Soft Gradient", "Water Ripples", "CursorGlow", "Metaballs"]),
    ]

    private static let bundledGroups: [String: String] = Dictionary(
        uniqueKeysWithValues: bundledGroupOrder.flatMap { group in group.shaders.map { ($0, group.name) } }
    )

    /// `// group: Name` within the first lines of the file.
    private static func headerGroup(of url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let head = (try? handle.read(upToCount: 512)).flatMap({ String(data: $0, encoding: .utf8) }) else { return nil }
        for line in head.split(separator: "\n").prefix(5) {
            let text = line.trimmingCharacters(in: .whitespaces)
            guard text.lowercased().hasPrefix("// group:") else { continue }
            let name = text.dropFirst("// group:".count).trimmingCharacters(in: .whitespaces)
            return name.isEmpty ? nil : name
        }
        return nil
    }

    /// Files bucketed by group: bundled groups in catalog order, other groups alphabetically, "Custom" last.
    static func grouped(_ files: [ShaderFile]) -> [(name: String, files: [ShaderFile])] {
        let buckets = Dictionary(grouping: files, by: \.group)
        let known = bundledGroupOrder.map(\.name)
        func rank(_ name: String) -> Int {
            if let index = known.firstIndex(of: name) { return index }
            return name == customGroup ? known.count + 1 : known.count
        }
        return buckets
            .sorted { (rank($0.key), $0.key) < (rank($1.key), $1.key) }
            .map { (name: $0.key, files: $0.value) }
    }

    /// Writes a starter shader with a unique name and returns it.
    static func createFromTemplate() throws -> ShaderFile {
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        var name = "NewShader"
        var n = 1
        while fm.fileExists(atPath: directory.appendingPathComponent("\(name).metal").path) {
            n += 1
            name = "NewShader\(n)"
        }
        let url = directory.appendingPathComponent("\(name).metal")
        try template.write(to: url, atomically: true, encoding: .utf8)
        return ShaderFile(name: name, url: url, group: customGroup)
    }

    private static let template = """
    // fragCoord: pixels, origin bottom-left. u.time (s), u.resolution (px), u.mouse.xy (px).
    // Save to hot-reload; compile errors appear in the menu bar menu.
    float4 mainImage(float2 fragCoord, constant Uniforms &u) {
        float2 uv = fragCoord / u.resolution;
        float3 col = 0.5 + 0.5 * cos(u.time + uv.xyx * 3.0 + float3(0.0, 2.0, 4.0));
        return float4(col, 1.0);
    }

    """

    static func compile(_ file: ShaderFile, device: MTLDevice) throws -> MTLLibrary {
        let user = try String(contentsOf: file.url, encoding: .utf8)
        // `#line` keeps compiler errors pointing at the user's file and line numbers.
        let source = "\(prelude)\n#line 1 \"\(file.url.lastPathComponent)\"\n\(user)\n\(entryPoint)"
        let options = MTLCompileOptions()
        options.fastMathEnabled = true
        return try device.makeLibrary(source: source, options: options)
    }

    private static let prelude = """
    #include <metal_stdlib>
    using namespace metal;

    struct Uniforms {
        float time;
        float2 resolution;
        float4 mouse;
    };

    struct VertexOut {
        float4 position [[position]];
        float2 uv;
    };

    // Single oversized triangle covering the screen; uv is 0..1 with origin bottom-left.
    vertex VertexOut vertexMain(uint vid [[vertex_id]]) {
        float2 p = float2((vid << 1) & 2, vid & 2);
        VertexOut out;
        out.position = float4(p * 2.0 - 1.0, 0.0, 1.0);
        out.uv = p;
        return out;
    }
    """

    private static let entryPoint = """
    fragment float4 fragmentMain(VertexOut in [[stage_in]], constant Uniforms &u [[buffer(0)]]) {
        return mainImage(in.uv * u.resolution, u);
    }
    """
}
