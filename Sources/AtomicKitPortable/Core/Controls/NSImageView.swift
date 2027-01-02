#if !canImport(AppKit)
import Foundation

/// A control that presents an image.
///
/// - Note: Pending in AtomicKit: Stores the image and its configuration. Drawing is pending.
open class NSImageView: NSControl {
    private var pendingImage: NSImage?

    /// The image to display.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var image: NSImage? {
        get {
            AtomicKitPending.note("NSImageView.image")
            return pendingImage
        }
        set {
            AtomicKitPending.note("NSImageView.image")
            pendingImage = newValue
        }
    }

    private var pendingSymbolConfiguration: NSImage.SymbolConfiguration?

    /// The symbol settings used to draw the image.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var symbolConfiguration: NSImage.SymbolConfiguration? {
        get {
            AtomicKitPending.note("NSImageView.symbolConfiguration")
            return pendingSymbolConfiguration
        }
        set {
            AtomicKitPending.note("NSImageView.symbolConfiguration")
            pendingSymbolConfiguration = newValue
        }
    }

    private var pendingContentTintColor: NSColor?

    /// An optional color used to tint the image.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var contentTintColor: NSColor? {
        get {
            AtomicKitPending.note("NSImageView.contentTintColor")
            return pendingContentTintColor
        }
        set {
            AtomicKitPending.note("NSImageView.contentTintColor")
            pendingContentTintColor = newValue
        }
    }

    /// Creates the control at the given frame.
    ///
    /// - Note: Pending in AtomicKit: Initializes its configuration.
    public override init(frame frameRect: NSRect = .zero) {
        AtomicKitPending.note("NSImageView.init(frame:)")
        super.init(frame: frameRect)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSImageView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
