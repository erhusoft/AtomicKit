#if !canImport(AppKit)
import Foundation
import AtomicGraphics

/// El objeto que los campos de texto avisan de su edición
/// (`AppKit.NSSearchFieldDelegate`, que hereda de `NSTextFieldDelegate`).
///
/// - Note: Pending in AtomicKit: el protocolo existe para que el código compile; los
///   avisos de edición no se entregan todavía.
public protocol NSSearchFieldDelegate: NSTextFieldDelegate {}

/// A field that shows text, and a label when it cannot be edited (`AppKit.NSTextField`).
///
/// It measures and draws its text as a text field of macOS 15 does: the bezel or border it has, its background,
/// and its text or placeholder, cut to its width by the line break mode. The measures keep those of the Mac for the
/// font of the system, so that views lay out as there.
///
/// - Note: Pending in AtomicKit: editing the text (the field editor) is not implemented yet.
open class NSTextField: NSControl {
    /// The dim text the field shows while it is empty (`AppKit.NSTextField.placeholderString`).
    open var placeholderString: String? {
        didSet { if placeholderString != oldValue { textDidChangeForDisplay() } }
    }

    /// The dim text with attributes the field shows while it is empty
    /// (`AppKit.NSTextField.placeholderAttributedString`).
    open var placeholderAttributedString: NSAttributedString? {
        didSet { textDidChangeForDisplay() }
    }

    weak var pendingDelegate: (any NSTextFieldDelegate)?

    /// The recipient of text field editing notifications.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var delegate: (any NSTextFieldDelegate)? {
        get {
            AtomicKitPending.note("NSTextField.delegate")
            return pendingDelegate
        }
        set {
            AtomicKitPending.note("NSTextField.delegate")
            pendingDelegate = newValue
        }
    }

    /// The color behind the text, painted when `drawsBackground` is on (`AppKit.NSTextField.backgroundColor`).
    open var backgroundColor: NSColor? = .textBackgroundColor {
        didSet { needsDisplay = true }
    }

    /// Whether the field paints its background color (`AppKit.NSTextField.drawsBackground`).
    open var drawsBackground = true {
        didSet { needsDisplay = true }
    }

    /// The color of the text that has none of its own (`AppKit.NSTextField.textColor`).
    open var textColor: NSColor? = .controlTextColor {
        didSet { needsDisplay = true }
    }

    /// Whether the field draws the sunken bezel of a field to type in (`AppKit.NSTextField.isBezeled`). A bezel and
    /// a border exclude each other: turning one on turns the other off.
    open var isBezeled: Bool {
        get { storedBezeled }
        set {
            storedBezeled = newValue
            if newValue { storedBordered = false }
            textDidChangeForDisplay()
        }
    }

    /// Whether the field draws a plain border (`AppKit.NSTextField.isBordered`). Turning it on turns the bezel off,
    /// and turning it off too, as AppKit does.
    open var isBordered: Bool {
        get { storedBordered }
        set {
            storedBordered = newValue
            storedBezeled = false
            textDidChangeForDisplay()
        }
    }

    private var storedBezeled = true
    private var storedBordered = false

    /// Whether the user can change the text (`AppKit.NSTextField.isEditable`).
    open var isEditable = true {
        didSet { if isEditable != oldValue { textDidChangeForDisplay() } }
    }

    /// Whether the user can select the text (`AppKit.NSTextField.isSelectable`).
    open var isSelectable = true

    /// The most lines a wrapping field shows, or 0 for as many as fit (`AppKit.NSTextField.maximumNumberOfLines`).
    open var maximumNumberOfLines = 0 {
        didSet { if maximumNumberOfLines != oldValue { textDidChangeForDisplay() } }
    }

    /// Creates a label with the given text (`AppKit.NSTextField.init(labelWithString:)`): no bezel, border or
    /// background, not editable nor selectable, in the label color, clipped at its end.
    public convenience init(labelWithString stringValue: String) {
        self.init(frame: .zero)
        makeLabel()
        self.stringValue = stringValue
    }

    /// Creates a label with the given attributed text (`AppKit.NSTextField.init(labelWithAttributedString:)`).
    public convenience init(labelWithAttributedString attributedStringValue: NSAttributedString) {
        self.init(frame: .zero)
        makeLabel()
        self.attributedStringValue = attributedStringValue
    }

    /// Creates a label that wraps its text and can be selected (`AppKit.NSTextField.init(wrappingLabelWithString:)`).
    public convenience init(wrappingLabelWithString stringValue: String) {
        self.init(frame: .zero)
        makeLabel()
        isSelectable = true
        lineBreakMode = .byWordWrapping
        self.stringValue = stringValue
    }

    /// Creates a field to type in that starts with the given text (`AppKit.NSTextField.init(string:)`).
    public convenience init(string stringValue: String) {
        self.init(frame: .zero)
        lineBreakMode = .byClipping
        alignment = .natural
        self.stringValue = stringValue
    }

    private func makeLabel() {
        isBezeled = false
        isBordered = false
        drawsBackground = false
        isEditable = false
        isSelectable = false
        textColor = .labelColor
        lineBreakMode = .byClipping
        alignment = .natural
    }

    /// Receives a notification when editing begins.
    ///
    /// - Note: Pending in AtomicKit: Requires delivery of text field editing events.
    open func textDidBeginEditing(_ notification: Notification) {
        AtomicKitPending.note("NSTextField.textDidBeginEditing(_:)")
    }

    /// Receives a notification when the text changes.
    ///
    /// - Note: Pending in AtomicKit: Requires delivery of text field editing events.
    open func textDidChange(_ notification: Notification) {
        AtomicKitPending.note("NSTextField.textDidChange(_:)")
    }

    /// Receives a notification when editing ends.
    ///
    /// - Note: Pending in AtomicKit: Requires delivery of text field editing events.
    open func textDidEndEditing(_ notification: Notification) {
        AtomicKitPending.note("NSTextField.textDidEndEditing(_:)")
    }

    /// Creates a field to type in at the given frame (`AppKit.NSTextField.init(frame:)`): bezeled, with the text
    /// background, editable, its text at the left and wrapping by words.
    public override init(frame: NSRect) {
        super.init(frame: frame)
        font = .systemFont(ofSize: NSFont.systemFontSize)
        appGaveFont = false
        alignment = .left
        lineBreakMode = .byWordWrapping
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSTextField.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        font = .systemFont(ofSize: NSFont.systemFontSize)
        appGaveFont = false
    }

    open override var isFlipped: Bool { true }

    // MARK: Measures

    /// The font the text is measured and drawn in.
    var resolvedFont: NSFont { font ?? .systemFont(ofSize: NSFont.systemFontSize) }

    /// The attributes text given as a plain string takes: the control's, and the text color.
    package override var defaultTextAttributes: [NSAttributedString.Key: Any] {
        var attributes = super.defaultTextAttributes
        if let textColor { attributes[.foregroundColor] = textColor }
        return attributes
    }

    /// Where the cell puts the text inside the bounds, as AppKit's text field cell does: all of it for a label, 2
    /// points in at the sides and 3 from the top inside a bezel or a border.
    var titleRect: NSRect {
        let inset: (x: Double, y: Double) = isBezeled || isBordered ? (2, 3) : (0, 0)
        return NSRect(x: inset.x, y: inset.y, width: max(0, bounds.width - 2 * inset.x),
                      height: max(0, bounds.height - inset.y))
    }

    /// How much taller than a line of text the field is: 5 points with a bezel, 4 with a border.
    private var frameHeightExtra: Double { isBezeled ? 5 : isBordered ? 4 : 0 }

    /// How much wider than its text the field is, besides the padding of the text: 4 points with a bezel or a border.
    private var frameWidthExtra: Double { isBezeled || isBordered ? 4 : 0 }

    /// The text to measure: the value, or the placeholder while the value is empty.
    private var measuredText: NSAttributedString {
        let value = attributedStringValue
        if value.length == 0, let placeholder = placeholderText { return placeholder }
        return value
    }

    /// The placeholder with its attributes, if the field has one.
    private var placeholderText: NSAttributedString? {
        if let placeholderAttributedString { return placeholderAttributedString }
        guard let placeholderString else { return nil }
        return NSAttributedString(string: placeholderString,
                                  attributes: [.font: resolvedFont, .foregroundColor: NSColor.placeholderTextColor])
    }

    /// The width of the text with the font filled in.
    private var textWidth: Double {
        ControlText.width(of: ControlText.displayed(measuredText, font: resolvedFont, color: .black, dark: false,
                                                    emphasized: false))
    }

    /// The size the text asks for (`AppKit.NSTextField.intrinsicContentSize`): a field that can be edited asks for
    /// no width; a label for its text, with its padding, rounded up, less its alignment insets. The height is a line
    /// of the font, and the bezel or border.
    open override var intrinsicContentSize: NSSize {
        let height = ControlText.lineHeight(of: resolvedFont) + frameHeightExtra
        guard !isEditable else { return NSSize(width: NSView.noIntrinsicMetric, height: height) }
        let cell = (textWidth + 2 * ControlText.padding + frameWidthExtra).rounded(.up)
        return NSSize(width: cell - alignmentRectInsets.left - alignmentRectInsets.right, height: height)
    }

    /// The size of the text, its padding and the bezel or border, no wider than `size` (`AppKit.NSControl.sizeThatFits(_:)`).
    open override func sizeThatFits(_ size: NSSize) -> NSSize {
        var width = textWidth + 2 * ControlText.padding + frameWidthExtra
        if isBezeled { width.round(.up) }
        return NSSize(width: min(width, size.width), height: ControlText.lineHeight(of: resolvedFont) + frameHeightExtra)
    }

    /// A label keeps 2 points at each side outside the part that lines up (`AppKit.NSView.alignmentRectInsets`).
    open override var alignmentRectInsets: NSEdgeInsets {
        isBezeled || isBordered ? NSEdgeInsets() : NSEdgeInsets(top: 0, left: 2, bottom: 0, right: 2)
    }

    /// The first baseline below the top (`AppKit.NSView.firstBaselineOffsetFromTop`).
    /// Inside a bezel AppKit says the baseline is a point higher once the app gives the field a font, even the one it
    /// had, though it draws the text at the same place.
    open override var firstBaselineOffsetFromTop: AtomicGraphics.CGFloat {
        ControlText.baseline(of: resolvedFont) + (isBezeled ? (appGaveFont ? 2 : 3) : isBordered ? 3 : 0)
    }

    /// Whether the app set the font, rather than the field keeping the one it starts with.
    private var appGaveFont = false

    /// The font of the text (`AppKit.NSControl.font`).
    open override var font: NSFont? {
        didSet { appGaveFont = true }
    }

    /// The last baseline above the bottom of the size the field asks for (`AppKit.NSView.lastBaselineOffsetFromBottom`).
    open override var lastBaselineOffsetFromBottom: AtomicGraphics.CGFloat {
        ControlText.lineHeight(of: resolvedFont) + frameHeightExtra - firstBaselineOffsetFromTop
    }

    // MARK: Drawing

    /// The text as the field draws it now: the value or the placeholder, with the colors of the look and of the row.
    var displayedText: NSAttributedString {
        let value = attributedStringValue
        let source = value.length == 0 ? (placeholderText ?? value) : value
        return ControlText.displayed(source, font: resolvedFont, color: textColor ?? .controlTextColor,
                                     dark: drawsDark, emphasized: cellBackgroundStyle == .emphasized)
    }

    /// The lines the field draws, cut or wrapped to `width`.
    func drawnLines(width: Double) -> [NSAttributedString] {
        let text = displayedText
        switch lineBreakMode {
        case .byWordWrapping, .byCharWrapping:
            var lines = ControlText.lines(of: text, width: width, byCharacters: lineBreakMode == .byCharWrapping)
            if maximumNumberOfLines > 0 { lines = Array(lines.prefix(maximumNumberOfLines)) }
            return lines
        case .byClipping:
            return [text]
        default:
            return [ControlText.truncated(text, toWidth: width, mode: lineBreakMode)]
        }
    }

    /// Draws the bezel or border, the background and the text (`AppKit.NSView.draw(_:)`).
    open override func draw(_ dirtyRect: NSRect) {
        guard let context = drawingContext else { return }
        drawFrame(in: context)
        let title = titleRect
        let available = max(0, title.width - 2 * ControlText.padding)
        let font = resolvedFont
        let step = ControlText.lineHeight(of: font)
        var baseline = title.minY + ControlText.baseline(of: font)
        context.pushClip(in: title)
        for line in drawnLines(width: available) {
            let width = ControlText.width(of: line)
            var x = title.minX + ControlText.padding
            switch alignment {
            case .center: x += (available - width) / 2
            case .right: x += available - width
            default: break
            }
            ControlText.draw(line, x: x, baseline: baseline, in: context)
            baseline += step
            if baseline - ControlText.baseline(of: font) >= title.maxY { break }
        }
        context.popClip()
    }

    /// The bezel or border and the background, in the colors macOS 15 draws them in.
    private func drawFrame(in context: AtomicGraphics.CGContext) {
        let box = NSRect(origin: .zero, size: bounds.size)
        let dark = drawsDark
        func fill(_ rect: NSRect, gray: Double, alpha: Double = 1) {
            context.setFillColor(AtomicGraphics.CGColor(red: gray, green: gray, blue: gray, alpha: alpha))
            context.fill(rect)
        }
        if drawsBackground, let color = backgroundColor?.resolved(dark: dark), color.alphaComponent > 0 {
            context.setFillColor(color.cgColor)
            context.fill(isBezeled || isBordered ? box.insetBy(dx: 1, dy: 1) : box)
        }
        guard (isBezeled || isBordered), box.width >= 2, box.height >= 2 else { return }
        // Light bezel: 217 at the top and sides, 179 along the bottom. Dark: 66 around. A plain border: 192, or 86.
        let side = isBezeled ? (dark ? 66.0 : 217.0) : (dark ? 86.0 : 192.0)
        let bottom = isBezeled && !dark ? 179.0 : side
        fill(NSRect(x: 0, y: 0, width: box.width, height: 1), gray: side / 255)
        fill(NSRect(x: 0, y: 1, width: 1, height: box.height - 2), gray: side / 255)
        fill(NSRect(x: box.width - 1, y: 1, width: 1, height: box.height - 2), gray: side / 255)
        fill(NSRect(x: 0, y: box.height - 1, width: box.width, height: 1), gray: bottom / 255)
    }
}

/// Un campo de texto de búsqueda, con la lupa y el botón de limpiar
/// (`AppKit.NSSearchField`).
///
/// - Note: Pending in AtomicKit: el tipo existe y guarda su delegado; no dibuja ni
///   edita todavía.
open class NSSearchField: NSTextField {
    /// El objeto que avisa de la búsqueda y su edición (`AppKit.NSSearchField.delegate`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; los avisos no se entregan
    ///   todavía.
    @_nonoverride
    open var delegate: (any NSSearchFieldDelegate)? {
        get { AtomicKitPending.note("NSSearchField.delegate"); return pendingDelegate as? any NSSearchFieldDelegate }
        set {
            AtomicKitPending.note("NSSearchField.delegate")
            pendingDelegate = newValue
        }
    }

    /// Crea el campo de búsqueda en el rectángulo dado
    /// (`AppKit.NSSearchField.init(frame:)`).
    public override init(frame: NSRect) {
        super.init(frame: frame)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSSearchField.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
}
#endif
