#if !canImport(AppKit)
import Foundation

/// A mutable attributed string that can be shared by text editing views.
///
/// - Note: Pending in AtomicKit: Uses Foundation for attributed storage and editing.
///   Text layout and layout-manager notifications are pending.
open class NSTextStorage: NSMutableAttributedString {
    /// Creates an empty text storage.
    ///
    /// - Note: Pending in AtomicKit: Initializes empty attributed storage.
    public override convenience init() {
        AtomicKitPending.note("NSTextStorage.init()")
        self.init(string: "")
    }

    /// Creates text storage with the given string.
    ///
    /// - Note: Pending in AtomicKit: Initializes attributed storage without a layout manager.
    public override init(string str: String) {
        AtomicKitPending.note("NSTextStorage.init(string:)")
        super.init(string: str)
    }

    /// Creates text storage with an initial string and attributes.
    ///
    /// - Note: Pending in AtomicKit: Initializes attributed storage without a layout manager.
    public override init(string str: String, attributes attrs: [NSAttributedString.Key: Any]? = nil) {
        AtomicKitPending.note("NSTextStorage.init(string:attributes:)")
        super.init(string: str, attributes: attrs)
    }

    /// Creates text storage from an attributed string.
    ///
    /// - Note: Pending in AtomicKit: Initializes attributed storage without a layout manager.
    public override init(attributedString attrStr: NSAttributedString) {
        AtomicKitPending.note("NSTextStorage.init(attributedString:)")
        super.init(attributedString: attrStr)
    }

    /// Decodes an archived attributed string.
    ///
    /// - Note: Pending in AtomicKit: Returns nil because TextKit archives are unsupported.
    public required init?(coder: NSCoder) {
        AtomicKitPending.note("NSTextStorage.init(coder:)")
        return nil
    }
}
#endif
