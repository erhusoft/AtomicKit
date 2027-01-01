import Foundation
import Testing
import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
import AtomicGraphics

@MainActor
private final class SampleDraggingInfo: AtomicKitPortable.NSDraggingInfo {
    let draggingSequenceNumber: Int
    let draggingLocation: AtomicKitPortable.NSPoint
    let draggingPasteboard: AtomicKitPortable.NSPasteboard

    init(sequence: Int, location: AtomicKitPortable.NSPoint, pasteboard: AtomicKitPortable.NSPasteboard) {
        self.draggingSequenceNumber = sequence
        self.draggingLocation = location
        self.draggingPasteboard = pasteboard
    }
}

@MainActor
@Suite("StatusBarPopoverAndDrag", .serialized)
struct StatusBarPopoverAndDragTests {
    @Test
    func headlessStatusBarAndPopoverManageLifecycle() {
        let bar = AtomicKitPortable.NSStatusBar(headless: true)
        let item = bar.statusItem(withLength: AtomicKitPortable.NSStatusItem.variableLength)
        item.configureButton(title: "Sync", systemImage: "star.fill")
        #expect(bar.items.count == 1)
        #expect(item.button?.image != nil)

        let popover = AtomicKitPortable.NSPopover(headless: true)
        popover.behavior = .transient
        popover.contentSize = AtomicGraphics.CGSize(width: 220, height: 140)
        popover.contentViewController = AtomicKitPortable.NSViewController()

        var toggled = 0
        item.onAction = {
            toggled += 1
            if popover.isShown {
                popover.performClose(nil)
            } else {
                popover.show(relativeTo: item, preferredEdge: .minY)
            }
        }

        item.triggerAction()
        #expect(toggled == 1)
        #expect(popover.isShown)

        item.triggerAction()
        #expect(toggled == 2)
        #expect(!popover.isShown)

        popover.close()
        bar.removeStatusItem(item)
        #expect(bar.items.isEmpty)
    }

    @Test
    func dragOperationAndPasteboardItemsCarryPayloads() {
        let op: AtomicKitPortable.NSDragOperation = [.copy, .move]
        #expect(op.contains(.copy))
        #expect(op.contains(.move))
        #expect(!op.contains(.delete))

        let item = AtomicKitPortable.NSPasteboardItem()
        let payload = Data("hello".utf8)
        #expect(item.setData(payload, forType: .string))
        #expect(item.types == [.string])
        #expect(item.data(forType: .string) == payload)

        let board = AtomicKitPortable.NSPasteboard()
        board.writeItems([item])
        let info = SampleDraggingInfo(
            sequence: 7,
            location: AtomicGraphics.CGPoint(x: 12, y: 24),
            pasteboard: board
        )
        #expect(info.draggingSequenceNumber == 7)
        #expect(info.draggingPasteboard.pasteboardItems?.first?.data(forType: .string) == payload)
    }
}
