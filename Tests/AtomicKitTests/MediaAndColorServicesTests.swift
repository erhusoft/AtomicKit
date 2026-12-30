import Testing
import AtomicKit
import AtomicGraphics
#if canImport(CoreGraphics)
import CoreGraphics
#endif

@MainActor
@Suite("MediaAndColorServices", .serialized)
struct MediaAndColorServicesTests {
    @Test
    func colorStoresSRGBComponentsAndSystemAccent() {
        let color = AtomicKit.NSColor(srgbRed: 0.25, green: 0.5, blue: 0.75, alpha: 0.8)
        #expect(color.redComponent == 0.25)
        #expect(color.greenComponent == 0.5)
        #expect(color.blueComponent == 0.75)
        #expect(color.alphaComponent == 0.8)
        #expect(color.cgColor.red == 0.25)

        let accent = AtomicKit.NSColor.systemControlAccentColor
        #expect(accent.alphaComponent > 0)
    }

    @Test
    func headlessColorPanelAndSamplerDeliverColors() {
        let panel = AtomicKit.NSColorPanel(headless: true)
        // The panel is a window of the shared application: left visible, it takes the key window that other
        // suites hand back with orderOut.
        defer { panel.close() }
        var received: [AtomicKit.NSColor] = []
        let initial = AtomicKit.NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
        panel.present(initial: initial, supportsOpacity: true) { received.append($0) }
        #expect(panel.isVisible)
        #expect(panel.color == initial)

        let picked = AtomicKit.NSColor(srgbRed: 0, green: 0.5, blue: 1, alpha: 0.75)
        panel.selectColor(picked)
        #expect(panel.color == picked)
        #expect(received == [picked])

        let sampler = AtomicKit.NSColorSampler(headless: true, headlessColor: picked)
        var sampled: AtomicKit.NSColor?
        sampler.show { sampled = $0 }
        #expect(sampled == picked)
    }

    @Test
    func fontAndImageInitializeAcrossPlatforms() {
        let font = AtomicKit.NSFont(name: "Helvetica", size: 14, weight: .bold, isBold: true, isItalic: true)
        #expect(font.pointSize == 14)
        #expect(font.isBold)
        #expect(font.isItalic)

        let system = AtomicKit.NSFont.systemFont(ofSize: 13, weight: .semibold)
        #expect(system.pointSize == 13)
        #expect(system.weight == .semibold)

        let blank = AtomicKit.NSImage(size: AtomicGraphics.CGSize(width: 24, height: 16))
        #expect(blank.size == AtomicGraphics.CGSize(width: 24, height: 16))

        let symbol = AtomicKit.NSImage(systemSymbolName: "star.fill", pointSize: 16, color: .controlAccentColor)
        #expect(symbol != nil)
        #expect((symbol?.size.width ?? 0) > 0)
    }

    @Test
    func graphicsContextSaveAndRestoreTracksCurrentContext() {
        let previous = AtomicKit.NSGraphicsContext.current
        AtomicKit.NSGraphicsContext.saveGraphicsState()
        let ctx = AtomicKit.NSGraphicsContext(flipped: true)
        AtomicKit.NSGraphicsContext.current = ctx
        #expect(AtomicKit.NSGraphicsContext.current === ctx)
        #expect(ctx.isFlipped)
        AtomicKit.NSGraphicsContext.restoreGraphicsState()
        #expect(AtomicKit.NSGraphicsContext.current === previous)
    }
}
