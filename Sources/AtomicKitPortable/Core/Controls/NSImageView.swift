#if !canImport(AppKit)
import Foundation
import AtomicGraphics
import AtomicCoreText

/// How an image view fits its image to its bounds (`AppKit.NSImageScaling`).
public enum NSImageScaling: UInt, Sendable {
    /// Shrinks the image, keeping its proportions, when it is larger than the bounds.
    case scaleProportionallyDown = 0
    /// Stretches the image to the bounds.
    case scaleAxesIndependently = 1
    /// Draws the image at its size.
    case scaleNone = 2
    /// Grows or shrinks the image to the bounds, keeping its proportions.
    case scaleProportionallyUpOrDown = 3
}

/// Where an image view puts an image that does not fill it (`AppKit.NSImageAlignment`).
public enum NSImageAlignment: UInt, Sendable {
    case alignCenter = 0
    case alignTop = 1
    case alignTopLeft = 2
    case alignTopRight = 3
    case alignLeft = 4
    case alignBottom = 5
    case alignBottomLeft = 6
    case alignBottomRight = 7
    case alignRight = 8
}

/// A control that shows an image (`AppKit.NSImageView`).
///
/// It draws its image as macOS 15 does in a table cell: a symbol in the tint color, or, when it has none, in the
/// secondary label color; white on the accent color of a selected row. Symbols are drawn as the outlines of the
/// glyph of the system's icon font that stands for them.
///
/// - Note: Pending in AtomicKit: an image of pixels is drawn one rectangle per pixel, and only up to 128 by 128
///   pixels, because AtomicGraphics has no command to draw an image yet. Symbols of SF Symbols have other shapes
///   and sizes than the icons of Windows that stand for them.
open class NSImageView: NSControl {
    /// The image to display (`AppKit.NSImageView.image`).
    open var image: NSImage? {
        didSet {
            invalidateIntrinsicContentSize()
            needsDisplay = true
        }
    }

    /// The size, weight and scale the symbol is drawn with (`AppKit.NSImageView.symbolConfiguration`).
    open var symbolConfiguration: NSImage.SymbolConfiguration? {
        didSet {
            invalidateIntrinsicContentSize()
            needsDisplay = true
        }
    }

    /// The color template images and symbols are drawn in (`AppKit.NSImageView.contentTintColor`).
    open var contentTintColor: NSColor? {
        didSet { needsDisplay = true }
    }

    /// How the image is fit to the bounds (`AppKit.NSImageView.imageScaling`).
    open var imageScaling: NSImageScaling = .scaleProportionallyDown {
        didSet { needsDisplay = true }
    }

    /// Where the image goes when it does not fill the bounds (`AppKit.NSImageView.imageAlignment`).
    open var imageAlignment: NSImageAlignment = .alignCenter {
        didSet { needsDisplay = true }
    }

    /// Whether the user can drop an image on the view (`AppKit.NSImageView.isEditable`).
    open var isEditable = false

    /// Creates the view at the given frame (`AppKit.NSImageView.init(frame:)`).
    public override init(frame frameRect: NSRect = .zero) {
        super.init(frame: frameRect)
    }

    /// The view read from an archive, as AppKit requires of every view (`AppKit.NSImageView.init(coder:)`).
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    /// Creates a view that shows the given image (`AppKit.NSImageView.init(image:)`).
    public convenience init(image: NSImage) {
        self.init(frame: .zero)
        self.image = image
    }

    /// The size of the image (`AppKit.NSImageView.intrinsicContentSize`), or no size without one.
    open override var intrinsicContentSize: NSSize {
        guard let image else { return NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric) }
        return NSSize(width: image.size.width, height: image.size.height)
    }

    // MARK: Drawing

    /// The point size a symbol is drawn at: the configuration's, with its scale, or the image's.
    var symbolPointSize: Double {
        guard let image else { return 0 }
        if let symbolConfiguration {
            let scale: Double = switch symbolConfiguration.scale {
            case .small: 0.78
            case .medium: 1
            case .large: 1.28
            }
            return Double(symbolConfiguration.pointSize) * scale
        }
        return image.symbolPointSize > 0 ? image.symbolPointSize : Double(image.size.height)
    }

    /// The color a template image or a symbol is drawn in, as macOS 15 draws it in a table cell.
    var templateColor: NSColor {
        if cellBackgroundStyle == .emphasized { return .white }
        return (contentTintColor ?? .secondaryLabelColor).resolved(dark: drawsDark)
    }

    /// Where the image goes in the bounds, by its scaling and alignment.
    func imageRect(for size: NSSize) -> NSRect {
        let box = NSRect(origin: .zero, size: bounds.size)
        guard size.width > 0, size.height > 0 else { return .zero }
        var drawn = size
        switch imageScaling {
        case .scaleAxesIndependently:
            return box
        case .scaleNone:
            break
        case .scaleProportionallyDown, .scaleProportionallyUpOrDown:
            let factor = min(box.width / size.width, box.height / size.height)
            if imageScaling == .scaleProportionallyUpOrDown || factor < 1 {
                drawn = NSSize(width: size.width * factor, height: size.height * factor)
            }
        }
        var x = (box.width - drawn.width) / 2, y = (box.height - drawn.height) / 2
        switch imageAlignment {
        case .alignLeft, .alignTopLeft, .alignBottomLeft: x = 0
        case .alignRight, .alignTopRight, .alignBottomRight: x = box.width - drawn.width
        default: break
        }
        switch imageAlignment {
        case .alignTop, .alignTopLeft, .alignTopRight: y = 0
        case .alignBottom, .alignBottomLeft, .alignBottomRight: y = box.height - drawn.height
        default: break
        }
        return NSRect(x: x, y: y, width: drawn.width, height: drawn.height)
    }

    /// Draws the image (`AppKit.NSView.draw(_:)`).
    open override func draw(_ dirtyRect: NSRect) {
        guard let image, let context = drawingContext else { return }
        if let name = image.systemSymbolName, let code = WindowsSystemSymbols.icons[name] {
            let size = symbolPointSize
            let color = image.isTemplate || contentTintColor != nil || cellBackgroundStyle == .emphasized
                ? templateColor : (image.symbolColor ?? templateColor).resolved(dark: drawsDark)
            drawSymbol(code, pointSize: size, color: color, in: imageRect(for: NSSize(width: size, height: size)),
                       context: context)
        } else {
            drawPixels(of: image, in: imageRect(for: image.size), context: context)
        }
    }

    /// Fills the outline of the icon font's glyph for a symbol, its ink centered in `rect`.
    private func drawSymbol(_ code: UInt16, pointSize: Double, color: NSColor, in rect: NSRect,
                            context: AtomicGraphics.CGContext) {
        guard pointSize > 0 else { return }
        // The icons of Windows fill their em a little more than symbols do; 0.94 keeps them as large, as the
        // rasterized symbols of AtomicKit do.
        let font = CTFontCreateWithName(WindowsSystemSymbols.family as CFString, pointSize * 0.94, nil)
        var character: UniChar = code
        var glyph: CGGlyph = 0
        guard CTFontGetGlyphsForCharacters(font, &character, &glyph, 1), glyph != 0 else { return }
        var box = AtomicGraphics.CGRect.zero
        _ = CTFontGetBoundingRectsForGlyphs(font, .default, &glyph, &box, 1)
        // Glyph space goes up from the baseline; the view goes down from its top.
        let x = rect.midX - (box.minX + box.width / 2)
        let y = rect.midY + (box.minY + box.height / 2)
        var place = AtomicGraphics.CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: x, ty: y)
        guard let path = CTFontCreatePathForGlyph(font, glyph, &place) else { return }
        context.setFillColor(color.cgColor)
        context.fillPath(path)
    }

    /// Draws an image of pixels one rectangle per pixel, the alpha of each as the image gives it, or the tint of a
    /// template in their place.
    private func drawPixels(of image: NSImage, in rect: NSRect, context: AtomicGraphics.CGContext) {
        let wide = image.pixelsWide, high = image.pixelsHigh
        guard wide > 0, high > 0, wide <= 128, high <= 128, rect.width > 0, rect.height > 0 else { return }
        let step = (x: rect.width / Double(wide), y: rect.height / Double(high))
        let tint = image.isTemplate ? templateColor : nil
        for row in 0..<high {
            for column in 0..<wide {
                let i = (row * wide + column) * 4
                let alpha = Double(image.pixels[i + 3]) / 255
                guard alpha > 0 else { continue }
                let color = tint.map {
                    AtomicGraphics.CGColor(red: $0.redComponent, green: $0.greenComponent, blue: $0.blueComponent,
                                           alpha: $0.alphaComponent * alpha)
                } ?? AtomicGraphics.CGColor(red: Double(image.pixels[i]) / 255, green: Double(image.pixels[i + 1]) / 255,
                                            blue: Double(image.pixels[i + 2]) / 255, alpha: alpha)
                context.setFillColor(color)
                context.fill(NSRect(x: rect.minX + Double(column) * step.x, y: rect.minY + Double(row) * step.y,
                                    width: step.x, height: step.y))
            }
        }
    }
}
#endif
