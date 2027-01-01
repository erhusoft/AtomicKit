import Foundation
import Testing
import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicGraphics
#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif
#if canImport(AppKit)
import AppKit
#endif

@MainActor
private final class SampleViewController: AtomicKitPortable.NSViewController {
    var loadCount = 0
    var didLoadCount = 0

    override func loadView() {
        loadCount += 1
        view = AtomicKitPortable.NSView(frame: AtomicGraphics.CGRect(x: 0, y: 0, width: 200, height: 120))
    }

    override func viewDidLoad() {
        didLoadCount += 1
    }
}

@MainActor
private final class SampleToolTipOwner: AtomicKitPortable.NSViewToolTipOwner {
    let text: String
    init(_ text: String) { self.text = text }

    func view(
        _ view: AtomicKitPortable.NSView,
        stringForToolTip tag: AtomicKitPortable.NSView.ToolTipTag,
        point: AtomicKitPortable.NSPoint,
        userData data: UnsafeMutableRawPointer?
    ) -> String {
        text
    }
}

@MainActor
private final class SampleTextInputClient: AtomicKitPortable.NSTextInputClient {
    var inserted = ""
    var marked = ""

    func insertText(_ string: Any, replacementRange: NSRange) {
        marked = ""
        inserted += (string as? String) ?? ""
    }

    func setMarkedText(_ string: Any, selectedRange: NSRange, replacementRange: NSRange) {
        marked = (string as? String) ?? ""
    }

    func unmarkText() { marked = "" }
    func hasMarkedText() -> Bool { !marked.isEmpty }
    func markedRange() -> NSRange { hasMarkedText() ? NSRange(location: 0, length: marked.utf16.count) : NSRange(location: NSNotFound, length: 0) }
    func selectedRange() -> NSRange { NSRange(location: NSNotFound, length: 0) }
    func attributedSubstring(forProposedRange range: NSRange, actualRange: NSRangePointer?) -> NSAttributedString? { nil }
    func validAttributesForMarkedText() -> [NSAttributedString.Key] { [] }
    func firstRect(forCharacterRange range: NSRange, actualRange: NSRangePointer?) -> AtomicKitPortable.NSRect { .zero }
    func characterIndex(for point: AtomicKitPortable.NSPoint) -> Int { NSNotFound }
}

@MainActor
@Suite("HostingAndServices", .serialized)
struct HostingAndServicesTests {
    @Test
    func cursorTracksCurrentStyleInHeadlessMode() {
        let previousHeadless = AtomicKitPortable.NSCursor.isHeadless
        AtomicKitPortable.NSCursor.isHeadless = true
        defer {
            AtomicKitPortable.NSCursor.arrow.set()
            AtomicKitPortable.NSCursor.isHeadless = previousHeadless
        }

        AtomicKitPortable.NSCursor.iBeam.set()
        #expect(AtomicKitPortable.NSCursor.current.style == .iBeam)

        AtomicKitPortable.NSCursor.resizeLeftRight.set()
        #expect(AtomicKitPortable.NSCursor.current.style == .resizeLeftRight)

        AtomicKitPortable.NSCursor.pointingHand.set()
        #expect(AtomicKitPortable.NSCursor.current.style == .pointingHand)

        #if canImport(AppKit)
        #expect(AtomicKitPortable.NSCursor.openHand.nativeCursor == AppKit.NSCursor.openHand)
        #expect(AtomicKitPortable.NSCursor.closedHand.nativeCursor == AppKit.NSCursor.closedHand)
        #endif
    }

    @Test
    func trackingAreaStoresConfigurationAndBridgesToNative() {
        let owner = NSObject()
        let area = AtomicKitPortable.NSTrackingArea(
            rect: AtomicGraphics.CGRect(x: 4, y: 8, width: 100, height: 50),
            options: [.mouseMoved, .mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect],
            owner: owner
        )
        #expect(area.rect == AtomicGraphics.CGRect(x: 4, y: 8, width: 100, height: 50))
        #expect(area.options.contains(.mouseMoved))
        #expect(area.owner === owner)

        #if canImport(AppKit)
        let native = area.makeNativeTrackingArea()
        #expect(native.options.contains(.mouseMoved))
        #expect(native.options.contains(.inVisibleRect))
        #expect(native.owner === owner)
        #endif
    }

    @Test
    func appearanceMatchesNamesAndBridgesToNative() throws {
        let darkOpt = AtomicKitPortable.NSAppearance(named: .darkAqua)
        let lightOpt = AtomicKitPortable.NSAppearance(named: .aqua)
        let dark = try #require(darkOpt)
        let light = try #require(lightOpt)
        #expect(dark.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua)
        #expect(light.bestMatch(from: [.aqua, .darkAqua]) == .aqua)
        #expect(dark != light)

        #if canImport(AppKit)
        let nativeDark = try #require(dark.nativeAppearance)
        #expect(nativeDark.name == .darkAqua)
        let roundTrippedOpt = AtomicKitPortable.NSAppearance(native: nativeDark)
        let roundTripped = try #require(roundTrippedOpt)
        #expect(roundTripped == dark)
        #endif
    }

    @Test
    func viewControllerLoadsViewLazilyOnce() {
        let controller = SampleViewController()
        controller.title = "Inspector"
        #expect(!controller.isViewLoaded)

        let view = controller.view
        #expect(controller.isViewLoaded)
        #expect(controller.loadCount == 1)
        #expect(controller.didLoadCount == 1)
        #expect(view.frame.size == AtomicGraphics.CGSize(width: 200, height: 120))
        #expect(controller.view === view)
        #expect(controller.loadCount == 1)
    }

    @Test
    func toolTipOwnerAndTextInputClientProtocolsWork() {
        let owner = SampleToolTipOwner("Save changes")
        let view = AtomicKitPortable.NSView(frame: .zero)
        #expect(owner.view(view, stringForToolTip: 1, point: .zero, userData: nil) == "Save changes")

        let client = SampleTextInputClient()
        client.setMarkedText("a", selectedRange: NSRange(location: 0, length: 1), replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(client.hasMarkedText())
        #expect(client.markedRange() == NSRange(location: 0, length: 1))
        client.insertText("á", replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(!client.hasMarkedText())
        #expect(client.inserted == "á")
    }

    @Test
    func headlessSaveAndOpenPanelsCompleteWithConfiguredResponse() {
        let save = AtomicKitPortable.NSSavePanel(headless: true)
        save.nameFieldStringValue = "report.txt"
        save.url = URL(fileURLWithPath: "/tmp/report.txt")
        save.headlessResponse = .OK
        #if canImport(UniformTypeIdentifiers)
        save.allowedContentTypes = [.plainText]
        #expect(save.allowedContentTypeIdentifiers == [UTType.plainText.identifier])
        #endif

        var saveResult: AtomicKitPortable.NSApplication.ModalResponse?
        save.begin { saveResult = $0 }
        #expect(saveResult == .OK)
        #expect(save.url?.lastPathComponent == "report.txt")

        let open = AtomicKitPortable.NSOpenPanel(headless: true)
        open.allowsMultipleSelection = true
        open.canChooseFiles = true
        open.canChooseDirectories = true
        open.urls = [URL(fileURLWithPath: "/tmp/a.txt"), URL(fileURLWithPath: "/tmp/b.txt")]
        open.headlessResponse = .OK

        var openResult: AtomicKitPortable.NSApplication.ModalResponse?
        open.beginModalOrSheetForKeyWindow { openResult = $0 }
        #expect(openResult == .OK)
        #expect(open.urls.count == 2)
    }

    @Test
    func headlessWorkspaceRecordsOpenedURLs() throws {
        let workspace = AtomicKitPortable.NSWorkspace.shared
        let previousHeadless = workspace.isHeadless
        workspace.isHeadless = true
        workspace.resetOpenedURLs()
        defer {
            workspace.resetOpenedURLs()
            workspace.isHeadless = previousHeadless
        }

        let url = try #require(URL(string: "https://example.com"))
        #expect(workspace.open(url))
        #expect(workspace.openedURLs == [url])
    }
}
