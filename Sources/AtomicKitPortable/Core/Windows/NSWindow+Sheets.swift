// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import Foundation

// The sheets of the windows, and what tells whether a window is minimized or is the main one: the API of AppKit, with
// the same helpers for sheets and alerts as on the Mac (NSWindow+ModalSheet.swift). The platform does the work.
extension NSWindow {
    /// The sheet shown over this window, if there is one (`AppKit.NSWindow.attachedSheet`).
    public var attachedSheet: NSWindow? { Self.platform?.attachedSheet(of: self) }

    /// The window this one is a sheet of (`AppKit.NSWindow.sheetParent`).
    public var sheetParent: NSWindow? { Self.platform?.sheetParent(of: self) }

    /// Whether the window is minimized (`AppKit.NSWindow.isMiniaturized`).
    public var isMiniaturized: Bool { Self.platform?.isMiniaturized(self) ?? false }

    /// Whether this is the window that stands for the app (`AppKit.NSWindow.isMainWindow`): not a popover, a panel or
    /// a sheet.
    public var isMainWindow: Bool { Self.platform?.isMainWindow(self) ?? false }

    /// Changes the frame of the window (`AppKit.NSWindow.setFrame(_:display:)`): its origin is that of the screen, with
    /// y going down as in Windows.
    public func setFrame(_ frame: NSRect, display flag: Bool) {
        guard let platform = Self.platform else {
            self.frame = frame
            return
        }
        platform.setFrame(of: self, to: frame, display: flag)
    }

    /// Shows `sheet` hanging from the top of the content of this window (`AppKit.NSWindow.beginSheet(_:completionHandler:)`).
    public func beginSheet(_ sheet: NSWindow, completionHandler handler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        presentSheet(sheet, isAlert: false, animates: false, completionHandler: handler)
    }

    /// Takes `sheet` off this window (`AppKit.NSWindow.endSheet(_:returnCode:)`).
    public func endSheet(_ sheet: NSWindow, returnCode: NSApplication.ModalResponse = .cancel) {
        dismissSheet(sheet, returnCode: returnCode)
    }

    /// Makes the window that shows a sheet or an alert over another window: able to take the keyboard, with no title
    /// bar, as the sheets of the Mac.
    public class func modalSheetWindow(contentRect: NSRect, isAlert: Bool) -> NSWindow {
        let window = NSWindow(contentRect: contentRect, styleMask: [.titled, .docModalWindow], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        return window
    }

    /// Gives the window the look of the dark or the light scheme of the system.
    public func setWindowAppearance(isDark: Bool) {
        appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
    }

    /// Shows `sheet` over this window: it hangs from the top of the content of this window, which takes no input while
    /// it is there, and goes with it when it moves. An alert is centered over it, with a fade and a scale when it
    /// animates. If a sheet is still over the window, it goes away at once.
    public func presentSheet(_ sheet: NSWindow, isAlert: Bool = false, animates: Bool = true, onCancel: (() -> Void)? = nil,
                             completionHandler handler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        Self.platform?.presentSheet(sheet, over: self, isAlert: isAlert, animates: animates, onCancel: onCancel,
                                    completionHandler: handler)
    }

    /// Takes `sheet` off this window, which takes input again, and tells whoever began it.
    public func dismissSheet(_ sheet: NSWindow, returnCode: NSApplication.ModalResponse = .cancel) {
        Self.platform?.dismissSheet(sheet, from: self, returnCode: returnCode)
    }

    /// Puts the sheet or the alert at `size`, in the middle of the window it is over.
    public func resizeAttachedSheet(to size: NSSize) {
        Self.platform?.resizeSheet(self, to: size)
    }
}
#endif
