#if !canImport(AppKit)
import Foundation

/// Receives text editing notifications from a control.
///
/// - Note: Pending in AtomicKit: Defines Swift callbacks that are not dispatched yet.
@MainActor
public protocol NSControlTextEditingDelegate: AnyObject {
    /// Receives a notification when the text changes.
    ///
    /// - Note: Pending in AtomicKit: Editing does not emit this notification yet.
    func controlTextDidChange(_ notification: Notification)

    /// Receives a notification when editing ends.
    ///
    /// - Note: Pending in AtomicKit: Editing does not emit this notification yet.
    func controlTextDidEndEditing(_ notification: Notification)
}

extension NSControlTextEditingDelegate {
    /// Receives a notification when the text changes.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func controlTextDidChange(_ notification: Notification) {
        AtomicKitPending.note("NSControlTextEditingDelegate.controlTextDidChange(_:)")
    }

    /// Receives a notification when editing ends.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func controlTextDidEndEditing(_ notification: Notification) {
        AtomicKitPending.note("NSControlTextEditingDelegate.controlTextDidEndEditing(_:)")
    }
}

/// Receives editing notifications from a text field.
///
/// - Note: Pending in AtomicKit: Delegates can adopt the editing callbacks.
@MainActor
public protocol NSTextFieldDelegate: NSControlTextEditingDelegate {}
#endif
