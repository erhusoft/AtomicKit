#if os(Windows)
import Testing
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

@Suite struct WindowsSystemSymbolTests {
    @Test func systemSymbolsUseWindowsGlyphs() throws {
        let image = try #require(NSImage(systemSymbolName: "house", accessibilityDescription: "Home"))
        #expect(image.accessibilityDescription == "Home")
        #expect(image.isTemplate)
        #expect(image.pixelsWide == 16)
        #expect(image.pixels.contains { $0 != 0 })
    }

    @Test func unknownSymbolsAreUnavailable() {
        #expect(NSImage(systemSymbolName: "not.a.symbol", accessibilityDescription: nil) == nil)
    }
}
#endif
