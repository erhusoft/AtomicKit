#if canImport(AppKit)
import AppKit
import Foundation
import Testing
@testable import AtomicKitPortable
import AtomicKit

/// The popover of the system opens on the same side whichever way the view counts its y, and its arrow points at
/// the edge of the anchor that `SwiftUI.Popover.arrowEdge` names: over the anchor for an arrow to its top or for
/// none, and under it for one to its bottom.
@MainActor @Suite(.serialized) struct NativeMacPopoverEdgeTests {
    /// A view whose y counts from the top, as the hosting of AtomicUI does.
    private final class FlipView: AppKit.NSView {
        override var isFlipped: Bool { true }
    }

    /// A window on screen whose anchor sits at the middle of its height, with room above and below it.
    private func makeWindow(flipped: Bool) -> (window: AppKit.NSWindow, anchor: AppKit.NSView) {
        let window = AppKit.NSWindow(contentRect: AppKit.NSRect(x: 300, y: 300, width: 340, height: 240),
                                     styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let content = flipped ? FlipView() : AppKit.NSView()
        content.frame = AppKit.NSRect(x: 0, y: 0, width: 340, height: 240)
        window.contentView = content
        let anchor = flipped ? FlipView() : AppKit.NSView()
        // In the middle of the height, so both sides have room and the preferred edge decides.
        anchor.frame = flipped ? AppKit.NSRect(x: 40, y: 108, width: 60, height: 24)
                               : AppKit.NSRect(x: 40, y: 108, width: 60, height: 24)
        content.addSubview(anchor)
        window.orderFrontRegardless()
        return (window, anchor)
    }

    /// Shows a popover beside the anchor and tells which side of it opened on.
    private func sideOfPopover(flipped: Bool, arrowEdge: AtomicKit.NSPopover.ArrowEdge?) throws -> String {
        let (window, anchor) = makeWindow(flipped: flipped)
        defer { window.close() }
        let popover = AtomicKit.NSPopover()
        popover.animates = false
        popover.contentSize = AtomicKit.NSSize(width: 200, height: 100)
        let content = AppKit.NSView(frame: AppKit.NSRect(x: 0, y: 0, width: 200, height: 100))
        popover.contentView = content
        // The rect counts its y from the top, as the layout of AtomicUI does.
        popover.show(relativeTo: AtomicKit.NSRect(x: 0, y: 0, width: 60, height: 24), of: anchor, arrowEdge: arrowEdge)
        let anchorScreen = window.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        let panel = try #require(content.window?.frame, "the popover is shown in its own window")
        popover.close()
        if panel.maxY <= anchorScreen.minY { return "below" }
        if panel.minY >= anchorScreen.maxY { return "above" }
        return "overlaps"
    }

    @Test func withoutAnEdgeItOpensOverTheAnchorInEitherCoordinateSystem() throws {
        #expect(try sideOfPopover(flipped: false, arrowEdge: nil) == "above")
        #expect(try sideOfPopover(flipped: true, arrowEdge: nil) == "above")
    }

    @Test func itsArrowPointsAtTheEdgeOfTheAnchorItIsGiven() throws {
        #expect(try sideOfPopover(flipped: false, arrowEdge: .top) == "above")
        #expect(try sideOfPopover(flipped: true, arrowEdge: .top) == "above")
        #expect(try sideOfPopover(flipped: false, arrowEdge: .bottom) == "below")
        #expect(try sideOfPopover(flipped: true, arrowEdge: .bottom) == "below")
    }
}
#endif
