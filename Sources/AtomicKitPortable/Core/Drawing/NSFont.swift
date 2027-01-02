#if !canImport(AppKit)
import Foundation
import AtomicGraphics
import AtomicCoreText

/// The number of a glyph in a font, as AppKit's older calls take it (`AppKit.NSGlyph`).
public typealias NSGlyph = UInt32

/// The representation of a font in an app (`AppKit.NSFont`).
///
/// On Windows it is a CTFont of AtomicCoreText, as on the Mac an NSFont is a CTFont: it goes wherever CoreText takes a
/// font, and the fonts that CoreText makes by itself (for characters a font lacks) are NSFonts, so the font of every run
/// of a line can be taken `as! NSFont`. What it measures comes from CoreText, so it is what a line of text is laid out
/// with.
open class NSFont: CTFont, @unchecked Sendable {
    /// The weight of a font (`AppKit.NSFont.Weight`), with the values of AppKit.
    public struct Weight: RawRepresentable, Hashable, Sendable {
        public let rawValue: AtomicGraphics.CGFloat
        public init(rawValue: AtomicGraphics.CGFloat) { self.rawValue = rawValue }
        public init(_ rawValue: AtomicGraphics.CGFloat) { self.rawValue = rawValue }

        public static let ultraLight = Weight(rawValue: -0.8)
        public static let thin = Weight(rawValue: -0.6)
        public static let light = Weight(rawValue: -0.4)
        public static let regular = Weight(rawValue: 0.0)
        public static let medium = Weight(rawValue: 0.23)
        public static let semibold = Weight(rawValue: 0.3)
        public static let bold = Weight(rawValue: 0.4)
        public static let heavy = Weight(rawValue: 0.56)
        public static let black = Weight(rawValue: 0.62)

        /// The named weights with their weights of OpenType, from the lightest.
        static let steps: [(weight: Weight, value: Int)] = [
            (.ultraLight, 100), (.thin, 200), (.light, 300), (.regular, 400), (.medium, 500), (.semibold, 600),
            (.bold, 700), (.heavy, 800), (.black, 900),
        ]

        /// The weight of OpenType (100 to 900) that this one is, between the named ones where it falls between them.
        var openTypeValue: Int {
            let steps = Self.steps
            if rawValue <= steps[0].weight.rawValue { return steps[0].value }
            for (low, high) in zip(steps, steps.dropFirst()) where rawValue <= high.weight.rawValue {
                let part = (rawValue - low.weight.rawValue) / (high.weight.rawValue - low.weight.rawValue)
                return low.value + Int((part * Double(high.value - low.value)).rounded())
            }
            return steps[steps.count - 1].value
        }

        /// The named weight nearest to a weight of OpenType.
        init(openTypeValue value: Int) {
            self = Self.steps.min { abs($0.value - value) < abs($1.value - value) }!.weight
        }
    }

    /// The name the font was asked for by (`AppKit.NSFont.fontName`).
    public let fontName: String
    /// The weight the font was asked for with.
    public let weight: Weight
    /// Whether the font was asked for bold.
    public let isBold: Bool
    /// Whether the font was asked for italic.
    public let isItalic: Bool

    /// A font that CoreText makes by itself, such as the one it takes for characters another font lacks.
    public required init(specification: CTFont.Specification) {
        fontName = specification.name
        weight = Weight(openTypeValue: specification.weight)
        isBold = specification.weight >= 700
        isItalic = specification.isItalic
        super.init(specification: specification)
    }

    /// A font of a family or a PostScript name, with a weight and the bold and italic traits. The fonts of the Mac that
    /// Windows lacks are taken by the nearest ones of Windows, as AtomicCoreText takes them.
    public init(name: String, size: Double, weight: Weight = .regular, isBold: Bool = false, isItalic: Bool = false) {
        fontName = name
        self.weight = weight
        self.isBold = isBold
        self.isItalic = isItalic
        let value = isBold ? max(700, weight.openTypeValue) : weight.openTypeValue
        super.init(specification: CTFont.Specification(name: name, size: size, weight: value, isItalic: isItalic))
        NSFont.makeCoreTextFontsNSFonts()
    }

    /// The font of a name and a size (`AppKit.NSFont.init(name:size:)`). Windows always has one near it, so this
    /// does not fail as AppKit does for a name it does not know.
    public convenience init?(name fontName: String, size fontSize: AtomicGraphics.CGFloat) {
        self.init(name: fontName, size: fontSize, weight: .regular)
    }

    /// Lets CoreText make NSFonts, so that the fonts it takes by itself are NSFonts too (the backend of Windows does
    /// it when the program loads; every font made here makes sure of it as well).
    package static func makeCoreTextFontsNSFonts() {
        if ObjectIdentifier(CTFont.fontClass) != ObjectIdentifier(NSFont.self) { CTFont.fontClass = NSFont.self }
    }

    // MARK: Fonts of the system

    private static let cacheLock = NSLock()
    nonisolated(unsafe) private static var cache: [CTFont.Specification: NSFont] = [:]

    /// The font of a specification, made once, as AppKit hands out the same font for the same request.
    static func shared(_ name: String, size: Double, weight: Weight = .regular, isItalic: Bool = false) -> NSFont {
        let size = size > 0 ? size : systemFontSize
        let key = CTFont.Specification(name: name, size: size, weight: weight.openTypeValue, isItalic: isItalic)
        cacheLock.lock()
        if let found = cache[key] {
            cacheLock.unlock()
            return found
        }
        cacheLock.unlock()
        let made = NSFont(name: name, size: size, weight: weight, isBold: weight.openTypeValue >= 700, isItalic: isItalic)
        cacheLock.lock()
        if cache.count > 256 { cache.removeAll() }
        cache[key] = made
        cacheLock.unlock()
        return made
    }

    /// The font of the interface at a size and a weight (`AppKit.NSFont.systemFont(ofSize:weight:)`).
    public static func systemFont(ofSize fontSize: Double, weight: Weight = .regular) -> NSFont {
        shared(".AppleSystemUIFont", size: fontSize, weight: weight)
    }

    /// The bold font of the interface (`AppKit.NSFont.boldSystemFont(ofSize:)`).
    public static func boldSystemFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont {
        systemFont(ofSize: fontSize, weight: .bold)
    }

    /// The font of labels (`AppKit.NSFont.labelFont(ofSize:)`): the one of the interface.
    public static func labelFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont {
        systemFont(ofSize: fontSize > 0 ? fontSize : labelFontSize)
    }

    /// The font of the content of controls (`AppKit.NSFont.controlContentFont(ofSize:)`).
    public static func controlContentFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont { systemFont(ofSize: fontSize) }

    /// The font of messages and alerts (`AppKit.NSFont.messageFont(ofSize:)`).
    public static func messageFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont { systemFont(ofSize: fontSize) }

    /// The font of menus (`AppKit.NSFont.menuFont(ofSize:)`).
    public static func menuFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont { systemFont(ofSize: fontSize) }

    /// The font of the titles of windows (`AppKit.NSFont.titleBarFont(ofSize:)`): the bold one of the interface.
    public static func titleBarFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont { boldSystemFont(ofSize: fontSize) }

    /// The font of tooltips (`AppKit.NSFont.toolTipsFont(ofSize:)`).
    public static func toolTipsFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont {
        systemFont(ofSize: fontSize > 0 ? fontSize : smallSystemFontSize)
    }

    /// The monospaced font of the interface (`AppKit.NSFont.monospacedSystemFont(ofSize:weight:)`).
    public static func monospacedSystemFont(ofSize fontSize: Double, weight: Weight) -> NSFont {
        shared(".AppleSystemUIFontMonospaced", size: fontSize, weight: weight)
    }

    /// The font of the interface with digits all of one width (`AppKit.NSFont.monospacedDigitSystemFont(ofSize:weight:)`).
    public static func monospacedDigitSystemFont(ofSize fontSize: AtomicGraphics.CGFloat, weight: Weight) -> NSFont {
        systemFont(ofSize: fontSize, weight: weight)
    }

    /// The fixed-pitch font the user chose (`AppKit.NSFont.userFixedPitchFont(ofSize:)`): Menlo on the Mac.
    public static func userFixedPitchFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont? {
        shared("Menlo", size: fontSize > 0 ? fontSize : 11)
    }

    /// The font the user chose for documents (`AppKit.NSFont.userFont(ofSize:)`): Helvetica on the Mac.
    public static func userFont(ofSize fontSize: AtomicGraphics.CGFloat) -> NSFont? {
        shared("Helvetica", size: fontSize > 0 ? fontSize : 12)
    }

    /// The size of the font of the interface (`AppKit.NSFont.systemFontSize`).
    public class var systemFontSize: AtomicGraphics.CGFloat { 13 }
    /// The size of the small font of the interface (`AppKit.NSFont.smallSystemFontSize`).
    public class var smallSystemFontSize: AtomicGraphics.CGFloat { 11 }
    /// The size of the font of labels (`AppKit.NSFont.labelFontSize`).
    public class var labelFontSize: AtomicGraphics.CGFloat { 10 }

    // MARK: Metrics

    /// The size of the font in points (`AppKit.NSFont.pointSize`).
    public var pointSize: AtomicGraphics.CGFloat { CTFontGetSize(self) }
    // `familyName` is CTFont's own (the family of Windows that draws), a String where AppKit has a String?: so
    // `if let family = font.familyName` does not compile here until AtomicCoreText gives that name up.
    /// The name of the font to show (`AppKit.NSFont.displayName`).
    public var displayName: String? { CTFontCopyDisplayName(self) }
    /// How far the font goes above the baseline (`AppKit.NSFont.ascender`).
    public var ascender: AtomicGraphics.CGFloat { CTFontGetAscent(self) }
    /// How far the font goes below the baseline, negative (`AppKit.NSFont.descender`).
    public var descender: AtomicGraphics.CGFloat { -CTFontGetDescent(self) }
    /// The space between lines the font asks for (`AppKit.NSFont.leading`).
    public var leading: AtomicGraphics.CGFloat { CTFontGetLeading(self) }
    /// The height of the capitals (`AppKit.NSFont.capHeight`).
    public var capHeight: AtomicGraphics.CGFloat { CTFontGetCapHeight(self) }
    /// The height of the small letters (`AppKit.NSFont.xHeight`).
    public var xHeight: AtomicGraphics.CGFloat { CTFontGetXHeight(self) }
    /// Where an underline goes, from the baseline (`AppKit.NSFont.underlinePosition`).
    public var underlinePosition: AtomicGraphics.CGFloat { CTFontGetUnderlinePosition(self) }
    /// How thick an underline is (`AppKit.NSFont.underlineThickness`).
    public var underlineThickness: AtomicGraphics.CGFloat { CTFontGetUnderlineThickness(self) }
    /// Whether all the glyphs of the font are of one width (`AppKit.NSFont.isFixedPitch`).
    public var isFixedPitch: Bool { CTFontGetSymbolicTraits(self).contains(.traitMonoSpace) }
    /// The number of glyphs in the font (`AppKit.NSFont.numberOfGlyphs`).
    public var numberOfGlyphs: Int { CTFontGetGlyphCount(self) }

    /// The same font in another size (`AppKit.NSFont.withSize(_:)`).
    public func withSize(_ fontSize: AtomicGraphics.CGFloat) -> NSFont {
        NSFont(name: fontName, size: fontSize, weight: weight, isBold: isBold, isItalic: isItalic)
    }

    // MARK: Glyphs

    /// The glyph of a name (`AppKit.NSFont.glyph(withName:)`): a name of the font, `uniXXXX`, or a character.
    public func glyph(withName name: String) -> NSGlyph {
        NSGlyph(CTFontGetGlyphWithName(self, name))
    }

    /// How far a glyph moves the pen (`AppKit.NSFont.advancement(forGlyph:)`).
    public func advancement(forGlyph glyph: NSGlyph) -> NSSize {
        advancement(forCGGlyph: CGGlyph(truncatingIfNeeded: glyph))
    }

    /// How far a glyph moves the pen (`AppKit.NSFont.advancement(forCGGlyph:)`).
    public func advancement(forCGGlyph glyph: CGGlyph) -> NSSize {
        var glyph = glyph
        var advance = AtomicGraphics.CGSize(width: 0, height: 0)
        CTFontGetAdvancesForGlyphs(self, .horizontal, &glyph, &advance, 1)
        return advance
    }

    /// The box of the ink of a glyph, from its origin, y up (`AppKit.NSFont.boundingRect(forCGGlyph:)`).
    public func boundingRect(forCGGlyph glyph: CGGlyph) -> NSRect {
        var glyph = glyph
        var box = AtomicGraphics.CGRect(x: 0, y: 0, width: 0, height: 0)
        CTFontGetBoundingRectsForGlyphs(self, .horizontal, &glyph, &box, 1)
        return box
    }
}
#endif
