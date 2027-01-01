#if !canImport(AppKit)
import Testing
import struct Foundation.Data
import struct Foundation.URL
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
#if os(Windows)
import WinSDK
@testable import AtomicKitWin32
#endif

/// Drags go through the API of AppKit: a view registers the types it takes and hears of a drag as a destination, and
/// a drag begins with a session that carries its items.
@MainActor @Suite(.serialized) struct DragAppKitAPITests {
    @MainActor private final class Target: NSView {
        var heard: [String] = []
        var texts: [String] = []
        var locations: [NSPoint] = []

        override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
            record("entered", sender)
            return .copy
        }
        override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
            record("updated", sender)
            return .copy
        }
        override func draggingExited(_ sender: (any NSDraggingInfo)?) { heard.append("exited") }
        override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
            record("performed", sender)
            return true
        }
        private func record(_ what: String, _ sender: any NSDraggingInfo) {
            heard.append(what)
            texts.append(sender.draggingPasteboard.string(forType: .string) ?? "")
            locations.append(convert(sender.draggingLocation, from: nil))
        }
    }

    @MainActor private final class Source: NSDraggingSource {
        func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
            context == .withinApplication ? .move : .copy
        }
    }

    @Test func aViewKeepsTheTypesItTakes() {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
        view.registerForDraggedTypes([.string, .fileURL])
        view.registerForDraggedTypes([.string])
        #expect(view.registeredDraggedTypes == [.string, .fileURL])
        view.unregisterDraggedTypes()
        #expect(view.registeredDraggedTypes.isEmpty)
    }

    @Test func aSessionCarriesItsItemsAndTheirText() {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
        let one = NSPasteboardItem(), two = NSPasteboardItem()
        one.setData(Data("first".utf8), forType: .string)
        two.setData(Data("second".utf8), forType: .string)
        let source = Source()
        let session = view.beginDraggingSession(with: [NSDraggingItem(pasteboardWriter: one), NSDraggingItem(pasteboardWriter: two)],
                                                event: NSEvent(type: .leftMouseDragged, location: NSPoint(x: 0, y: 0)), source: source)
        #expect(session.draggingPasteboard.string(forType: .string) == "first\nsecond")
        #expect(session.draggingPasteboard.pasteboardItems?.count == 2)
        #expect(session.source.draggingSession(session, sourceOperationMaskFor: .withinApplication) == .move)
        let next = view.beginDraggingSession(with: [], event: NSEvent(type: .leftMouseDragged, location: NSPoint(x: 0, y: 0)),
                                             source: source)
        #expect(next.draggingSequenceNumber > session.draggingSequenceNumber)
    }

    #if os(Windows)
    @Test(.enabled(if: Desktop.isPresent)) func aDragOfAnotherAppGoesToTheViewUnderIt() throws {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
        let left = Target(frame: NSRect(x: 0, y: 0, width: 150, height: 200))
        let right = Target(frame: NSRect(x: 150, y: 0, width: 150, height: 200))
        content.addSubview(left)
        content.addSubview(right)
        window.contentView = content
        let hwnd = try #require(window.hwnd)
        let key = UInt(bitPattern: hwnd)
        #expect(WindowsDnDRouter.shared.routes[key] == nil, "nothing takes drops yet")
        left.registerForDraggedTypes([.string])
        right.registerForDraggedTypes([.string])
        let route = try #require(WindowsDnDRouter.shared.routes[key], "a view took drop types")
        window.setFrame(NSRect(x: 100, y: 100, width: 300, height: 200), display: false)
        let origin = window.frame.origin
        func at(_ x: Double, _ y: Double) -> (Int32, Int32) { (Int32(origin.x + x), Int32(origin.y + y)) }
        let (x1, y1) = at(20, 30), (x2, y2) = at(40, 30), (x3, y3) = at(200, 50)
        let hello: () -> WindowsDnDRouter.Items = { [[(.string, Data("hello".utf8))]] }
        #expect(route.enter(x1, y1, 0, hello) == 1)
        #expect(route.over(x2, y2, 0, hello) == 1)
        #expect(route.over(x3, y3, 0, hello) == 1)
        route.drop(x3, y3, 0, hello)
        #expect(left.heard == ["entered", "updated", "exited"])
        #expect(right.heard == ["entered", "performed"])
        #expect(left.texts.allSatisfy { $0 == "hello" } && right.texts.allSatisfy { $0 == "hello" })
        #expect(left.locations.first == NSPoint(x: 20, y: 30))
        #expect(right.locations.last == NSPoint(x: 50, y: 50))
        left.unregisterDraggedTypes()
        right.unregisterDraggedTypes()
        #expect(WindowsDnDRouter.shared.routes[key] == nil)
    }

    /// What this app drags goes to the others in the formats of the system, as the clipboard gives them: the items as
    /// they are for apps of AtomicKit, and text, files and links for the rest.
    @Test func whatThisAppDragsGoesOutInTheFormatsOfTheSystem() throws {
        let file = URL(fileURLWithPath: "C:\\Temp\\dragged.txt")
        let items: WindowsDnDRouter.Items = [
            [(.fileURL, Data(file.absoluteString.utf8)), (.string, Data("dragged.txt".utf8)),
             (.URL, Data("https://example.com/a".utf8)), (NSPasteboard.PasteboardType("com.example.note"), Data([1]))],
            [(.string, Data("second".utf8))],
        ]
        let itemsFormat = "com.atomickit.pasteboard-items".withCString(encodedAs: UTF16.self) { RegisterClipboardFormatW($0) }
        struct Without: Win32Pasteboard.Source {
            let dragged: WindowsDnDRouter.Dragged, left: UINT
            func formats() -> [UINT] { dragged.formats().filter { $0 != left } }
            func data(_ format: UINT) -> Data? { format == left ? nil : dragged.data(format) }
        }
        // An app of AtomicKit reads the same items back; the rest read the formats of the system.
        let (back, other, hasFiles) = WindowsDnDRouter.shared.withDragData(payloadId: 9, items: items) { dragged in
            (Win32Pasteboard.items(from: dragged), Win32Pasteboard.items(from: Without(dragged: dragged, left: itemsFormat)),
             dragged.formats().contains(UINT(CF_HDROP)))
        }
        #expect(back.map { $0.map(\.type) } == items.map { $0.map(\.type) })
        #expect(back.last?.first?.data == Data("second".utf8))
        let first = try #require(other.first)
        #expect(other.count == 1)
        #expect(first.map(\.type) == [.fileURL, .string, .URL, NSPasteboard.PasteboardType("com.example.note")])
        #expect(String(decoding: first[0].data, as: UTF8.self).hasSuffix("dragged.txt"))
        #expect(String(decoding: first[1].data, as: UTF8.self) == "dragged.txt\nsecond")
        #expect(hasFiles)
    }

    /// Where the source allows a copy, Explorer is offered only a copy, so it never takes a file away from the app.
    @Test func outsideTheAppACopyIsOfferedWhereItIsAllowed() {
        #expect(NSWindow.effects(.every) == 1 | 4)
        #expect(NSWindow.effects(.copy) == 1)
        #expect(NSWindow.effects(.move) == 2)
        #expect(NSWindow.effects([.copy, .move]) == 1)
        #expect(NSWindow.effects([]) == 1)
    }

    /// What another app drags arrives with the types of AppKit: text, the files of Explorer, a link of a browser and the
    /// types that apps of AtomicKit name by their identifier.
    @Test func whatAnotherAppDragsIsReadAsTheTypesOfAppKit() throws {
        struct Dragged: Win32Pasteboard.Source {
            var held: [UINT: Data] = [:]
            func formats() -> [UINT] { held.keys.sorted() }
            func data(_ format: UINT) -> Data? { held[format] }
        }
        func utf16(_ text: String) -> Data { Data((text.utf16 + [0]).flatMap { [UInt8($0 & 0xFF), UInt8($0 >> 8)] }) }
        func format(_ name: String) -> UINT { name.withCString(encodedAs: UTF16.self) { RegisterClipboardFormatW($0) } }
        var files = Data([20, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0])
        files += utf16("C:\\Temp\\a.txt") + utf16("C:\\Temp\\b c.png") + Data([0, 0])
        var dragged = Dragged()
        dragged.held[UINT(CF_UNICODETEXT)] = utf16("hola")
        dragged.held[UINT(CF_HDROP)] = files
        dragged.held[format("UniformResourceLocatorW")] = utf16("https://example.com/a")
        dragged.held[format("com.example.note")] = Data([7, 8])
        let items = Win32Pasteboard.items(from: dragged)
        #expect(items.count == 2, "each file is an item")
        let first = try #require(items.first)
        #expect(first.map(\.type) == [.fileURL, .string, .URL, NSPasteboard.PasteboardType("com.example.note")])
        #expect(String(decoding: first[0].data, as: UTF8.self).hasSuffix("a.txt"))
        #expect(String(decoding: first[1].data, as: UTF8.self) == "hola")
        #expect(String(decoding: first[2].data, as: UTF8.self) == "https://example.com/a")
        #expect(first[3].data == Data([7, 8]))
        #expect(items.last.map { String(decoding: $0[0].data, as: UTF8.self).hasSuffix("b%20c.png") } == true)
        #expect(Win32Pasteboard.items(from: Dragged()).isEmpty)
    }
    #endif
}
#endif
