import Testing
import CoreGraphics
@testable import AppKit

@Suite("AppKitTests")
struct AppKitTests {
    @Test
    func testWindowAndColorInitialization() {
        let origin = CGPoint(x: 0, y: 0)
        let size = CGSize(width: 800, height: 600)
        let rect = CGRect(origin: origin, size: size)
        #expect(rect.origin.x == 0)
        #expect(rect.size.width == 800)

        let color = NSColor.controlAccentColor
        #expect(color.cgColor.alpha == 1.0)
    }
}
