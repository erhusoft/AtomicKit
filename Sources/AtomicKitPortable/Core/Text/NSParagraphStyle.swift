#if !canImport(AppKit)
import Foundation

/// The paragraph formatting associated with attributed text.
///
/// - Note: Pending in AtomicKit: Stores paragraph wrapping settings for future layout.
open class NSParagraphStyle: NSObject {
    fileprivate var pendingLineBreakMode: NSLineBreakMode = .byWordWrapping
    fileprivate var storedAlignment: NSTextAlignment = .natural

    /// The style text has when it has none (`AppKit.NSParagraphStyle.default`).
    open class var `default`: NSParagraphStyle { NSParagraphStyle() }

    /// How the lines line up (`AppKit.NSParagraphStyle.alignment`).
    open var alignment: NSTextAlignment { storedAlignment }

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
    /// How the lines line up (`AppKit.NSMutableParagraphStyle.alignment`).
    open override var alignment: NSTextAlignment {
        get { storedAlignment }
        set { storedAlignment = newValue }
    }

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
