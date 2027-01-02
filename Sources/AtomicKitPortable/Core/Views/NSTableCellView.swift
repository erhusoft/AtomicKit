#if !canImport(AppKit)
import Foundation

extension NSView {
    /// How what a view shows stands out from what is behind it (`AppKit.NSView.BackgroundStyle`): a cell of a
    /// selected row in the focus shows `.emphasized`.
    public enum BackgroundStyle: Int, Sendable {
        case normal = 0
        case emphasized = 1
        case raised = 2
        case lowered = 3
    }
}

/// A view used to present a cell in a table (`AppKit.NSTableCellView`).
///
/// It places nothing by itself: its text field and image view go where their frames or constraints put them. The
/// table tells it how its row stands out.
open class NSTableCellView: NSView {
    /// The text field displaying the cell label (`AppKit.NSTableCellView.textField`).
    open weak var textField: NSTextField?

    /// The image view of the cell (`AppKit.NSTableCellView.imageView`).
    open weak var imageView: NSImageView?

    /// The value the cell shows (`AppKit.NSTableCellView.objectValue`).
    open var objectValue: Any?

    /// How the cell stands out from its row (`AppKit.NSTableCellView.backgroundStyle`): `.emphasized` in a
    /// selected row that has the focus, `.normal` otherwise.
    /// The cell passes it on to the controls it holds, as AppKit does to their cells: a label then draws its label
    /// colors in white, and an image view its template images.
    open var backgroundStyle: NSView.BackgroundStyle = .normal {
        didSet {
            guard backgroundStyle != oldValue else { return }
            for case let control as NSControl in subviews { control.cellBackgroundStyle = backgroundStyle }
            needsDisplay = true
        }
    }

    /// Creates the view at the given frame (`AppKit.NSTableCellView.init(frame:)`).
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    /// Creates a view with a zero frame.
    public convenience init() {
        self.init(frame: .zero)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSTableCellView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
