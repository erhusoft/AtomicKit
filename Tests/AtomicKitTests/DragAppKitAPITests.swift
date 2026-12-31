#if !canImport(AppKit)
import Testing
import struct Foundation.Data
@testable import AtomicKitPortable
import AtomicKit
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
        #expect(session.text == "first\nsecond")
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
        #expect(route.enter(x1, y1, 0, "hello") == 1)
        #expect(route.over(x2, y2, 0, "hello") == 1)
        #expect(route.over(x3, y3, 0, "hello") == 1)
        route.drop(x3, y3, 0, "hello")
        #expect(left.heard == ["entered", "updated", "exited"])
        #expect(right.heard == ["entered", "performed"])
        #expect(left.texts.allSatisfy { $0 == "hello" } && right.texts.allSatisfy { $0 == "hello" })
        #expect(left.locations.first == NSPoint(x: 20, y: 30))
        #expect(right.locations.last == NSPoint(x: 50, y: 50))
        left.unregisterDraggedTypes()
        right.unregisterDraggedTypes()
        #expect(WindowsDnDRouter.shared.routes[key] == nil)
    }
    #endif
}
#endif
