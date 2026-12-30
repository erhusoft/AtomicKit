#if !canImport(AppKit)
import Foundation

/// The paragraph formatting associated with attributed text.
///
/// - Note: Pending in AtomicKit: Stores paragraph wrapping settings for future layout.
open class NSParagraphStyle: NSObject {
    fileprivate var pendingLineBreakMode: NSLineBreakMode = .byWordWrapping

    /// The wrapping or truncation rule for the paragraph.
    ///
    /// - Note: Pending in AtomicKit: Returns the stored mode.
    open var lineBreakMode: NSLineBreakMode {
        AtomicKitPending.note("NSParagraphStyle.lineBreakMode")
        return pendingLineBreakMode
    }
}

/// A paragraph style that can be edited.
///
/// - Note: Pending in AtomicKit: Stores the wrapping mode for future layout.
open class NSMutableParagraphStyle: NSParagraphStyle {
    /// The wrapping or truncation rule for the paragraph.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open override var lineBreakMode: NSLineBreakMode {
        get {
            AtomicKitPending.note("NSMutableParagraphStyle.lineBreakMode")
            return pendingLineBreakMode
        }
        set {
            AtomicKitPending.note("NSMutableParagraphStyle.lineBreakMode")
            pendingLineBreakMode = newValue
        }
    }
}

extension NSAttributedString.Key {
    /// The key for a paragraph style attribute.
    public static let paragraphStyle = Self(rawValue: "NSParagraphStyle")
}
#endif
