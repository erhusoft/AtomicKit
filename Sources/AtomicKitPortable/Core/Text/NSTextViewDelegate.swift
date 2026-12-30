#if !canImport(AppKit)
import Foundation

/// Receives notifications about text editing.
///
/// - Note: Pending in AtomicKit: Defines Swift callbacks that are not dispatched yet.
@MainActor
public protocol NSTextDelegate: AnyObject {
    /// Receives a notification when editing begins.
    ///
    /// - Note: Pending in AtomicKit: Editing does not emit this notification yet.
    func textDidBeginEditing(_ notification: Notification)

    /// Receives a notification when the text changes.
    ///
    /// - Note: Pending in AtomicKit: Editing does not emit this notification yet.
    func textDidChange(_ notification: Notification)

    /// Receives a notification when editing ends.
    ///
    /// - Note: Pending in AtomicKit: Editing does not emit this notification yet.
    func textDidEndEditing(_ notification: Notification)
}

extension NSTextDelegate {
    /// Receives a notification when editing begins.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func textDidBeginEditing(_ notification: Notification) {
        AtomicKitPending.note("NSTextDelegate.textDidBeginEditing(_:)")
    }

    /// Receives a notification when the text changes.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func textDidChange(_ notification: Notification) {
        AtomicKitPending.note("NSTextDelegate.textDidChange(_:)")
    }

    /// Receives a notification when editing ends.
    ///
    /// - Note: Pending in AtomicKit: Provides the default for an optional callback.
    public func textDidEndEditing(_ notification: Notification) {
        AtomicKitPending.note("NSTextDelegate.textDidEndEditing(_:)")
    }
}

/// Receives editing notifications from a text view.
///
/// - Note: Pending in AtomicKit: Delegates can adopt the editing callbacks.
@MainActor
public protocol NSTextViewDelegate: NSTextDelegate {}
#endif
