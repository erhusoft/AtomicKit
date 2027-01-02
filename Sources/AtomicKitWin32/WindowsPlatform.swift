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

    /// A move of the pointer that waits in the queue of the thread: a drag while the left button is down.
    package func nextEvent(matching mask: NSEventEventTypeMask, dequeue: Bool) -> NSEvent? {
        guard !mask.isDisjoint(with: [.mouseMoved, .leftMouseDragged]) else { return nil }
        var message = MSG()
        let remove = UINT(dequeue ? PM_REMOVE : PM_NOREMOVE)
        guard PeekMessageW(&message, nil, UINT(WM_MOUSEMOVE), UINT(WM_MOUSEMOVE), remove) else { return nil }
        let type: NSEventType = (message.wParam & WPARAM(MK_LBUTTON)) != 0 ? .leftMouseDragged : .mouseMoved
        guard mask.contains(NSEventEventTypeMask(type)) else { return nil }
        let x = Double(Int16(truncatingIfNeeded: message.lParam & 0xFFFF))
        let y = Double(Int16(truncatingIfNeeded: (message.lParam >> 16) & 0xFFFF))
        return NSEvent(type: type, location: NSPoint(x: x, y: y), modifierFlags: WindowsEventLoop.modifiers,
                       timestamp: WindowsEventLoop.time)
    }

    /// Where the pointer is on the screen, from any thread.
    package nonisolated static func cursorLocation() -> AtomicKitPortable.NSPoint {
        var point = POINT(x: 0, y: 0)
        GetCursorPos(&point)
        return NSPoint(x: Double(point.x), y: Double(point.y))
    }

    package func show(_ cursor: NSCursor) {
        cursor.show()
    }

    package func popUp(_ menu: NSMenu, positioning item: NSMenuItem?, at location: AtomicKitPortable.NSPoint, in view: NSView?) -> Bool {
        // Without a view the place is on the screen, and the menu goes over the window in front.
        guard let window = view?.window ?? NSApp.keyWindow ?? NSApp.windows.first,
              let contextView = view ?? window.contentView else { return false }
        let place: AtomicKitPortable.NSPoint
        if let view {
            let zero = view.actionLocation(fromWindow: .zero)
            place = NSPoint(x: location.x - zero.x, y: location.y - zero.y)
        } else {
            guard let hwnd = window.hwnd else { return false }
            var point = POINT(x: LONG(location.x.rounded()), y: LONG(location.y.rounded()))
            ScreenToClient(hwnd, &point)
            place = NSPoint(x: Double(point.x), y: Double(point.y))
        }
        var chosen = false
        let entries = menu.windowsItems(contextView: contextView).map { entry in
            var entry = entry
            let action = entry.action
            entry.action = { chosen = true; action() }
            return entry
        }
        WindowsMenu.popUp(entries, at: place, over: item.flatMap { item in menu.items.firstIndex { $0 === item } },
                          minimumWidth: menu.minimumWidth, fontSize: Double(menu.font?.pointSize ?? 13), in: window)
        return chosen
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
