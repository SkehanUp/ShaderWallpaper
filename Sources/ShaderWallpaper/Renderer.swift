import AppKit
import MetalKit
import QuartzCore

/// Layout matches the `Uniforms` struct in the Metal prelude (float, float2, float4 -> 32 bytes).
struct Uniforms {
    var time: Float = 0
    private var pad: Float = 0
    var resolution: SIMD2<Float> = .zero
    var mouse: SIMD4<Float> = .zero
}

struct PipelineError: LocalizedError {
    let missing: String
    var errorDescription: String? { "Compiled library has no function '\(missing)'" }
}

final class Renderer: NSObject, MTKViewDelegate {
    private let queue: MTLCommandQueue
    private let screen: NSScreen
    private var pipeline: MTLRenderPipelineState?
    private let pixelFormat: MTLPixelFormat
    private static let start = CACurrentMediaTime()

    init?(device: MTLDevice, view: MTKView, screen: NSScreen) {
        guard let queue = device.makeCommandQueue() else { return nil }
        self.queue = queue
        self.screen = screen
        self.pixelFormat = view.colorPixelFormat
        super.init()
    }

    func use(_ library: MTLLibrary) throws {
        guard let vertex = library.makeFunction(name: "vertexMain") else { throw PipelineError(missing: "vertexMain") }
        guard let fragment = library.makeFunction(name: "fragmentMain") else { throw PipelineError(missing: "fragmentMain") }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        pipeline = try library.device.makeRenderPipelineState(descriptor: descriptor)
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let pipeline,
              let drawable = view.currentDrawable,
              let pass = view.currentRenderPassDescriptor,
              let buffer = queue.makeCommandBuffer(),
              let encoder = buffer.makeRenderCommandEncoder(descriptor: pass)
        else { return }

        let size = view.drawableSize
        var uniforms = Uniforms()
        uniforms.time = Float(CACurrentMediaTime() - Self.start)
        uniforms.resolution = SIMD2(Float(size.width), Float(size.height))
        uniforms.mouse = mouse(in: size)

        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }

    /// The wallpaper window never receives events, so poll the global cursor position.
    private func mouse(in drawableSize: CGSize) -> SIMD4<Float> {
        let frame = screen.frame
        let location = NSEvent.mouseLocation
        let x = (location.x - frame.minX) / frame.width * drawableSize.width
        let y = (location.y - frame.minY) / frame.height * drawableSize.height
        return SIMD4(Float(x), Float(y), 0, 0)
    }
}
