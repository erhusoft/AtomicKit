// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import AtomicKitPortable
import Foundation
import AtomicGraphics
import WinSDK

/// The application on Windows: the loop of messages, the look of the system, the pointer, context menus and the
/// timer of window animations.
@MainActor
package final class WindowsApplicationPlatform: NSApplicationPlatform {
    package init() {}

    package func runEventLoop(while isRunning: @escaping () -> Bool) {
        WindowsEventLoop.run(while: isRunning)
    }

    package func stopEventLoop() {
        PostQuitMessage(0)
    }

    package var systemIsDark: Bool { WindowsAppearance.isDark }

    /// Where the pointer is on the screen, from any thread.
    package nonisolated static func cursorLocation() -> AtomicKitPortable.NSPoint {
        var point = POINT(x: 0, y: 0)
        GetCursorPos(&point)
        return NSPoint(x: Double(point.x), y: Double(point.y))
    }

    package func show(_ cursor: NSCursor) {
        cursor.show()
    }

    package func popUp(_ menu: NSMenu, positioning item: NSMenuItem?, at location: AtomicKitPortable.NSPoint, in view: NSView) {
        guard let window = view.window else { return }
        let zero = view.actionLocation(fromWindow: .zero)
        let entries = menu.windowsItems(contextView: view)
        WindowsMenu.popUp(entries, at: NSPoint(x: location.x - zero.x, y: location.y - zero.y),
                          over: item.flatMap { item in menu.items.firstIndex { $0 === item } }, in: window)
    }

    package func animate(duration: TimeInterval, step: @escaping (Double) -> Void, done: @escaping () -> Void) {
        WindowsWindowAnimations.run(duration: duration, step: step, done: done)
    }
}

/// Popovers on Windows, each in a borderless window of its own.
@MainActor
package final class WindowsPopoverPresenter: NSPopoverPresenter {
    package init() {}

    package func show(_ popover: NSPopover, relativeTo rect: AtomicKitPortable.NSRect, of view: NSView, preferredEdge: NSPopover.Edge) {
        popover.windowsShow(relativeTo: rect, of: view, preferredEdge: preferredEdge)
    }

    package func updateContent(of popover: NSPopover) { popover.windowsUpdateContent() }
    package func place(_ popover: NSPopover) { popover.windowsPlace() }
    package func close(_ popover: NSPopover) { popover.windowsClose() }
}
#endif
