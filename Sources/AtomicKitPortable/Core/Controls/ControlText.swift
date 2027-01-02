#if !canImport(AppKit)
import Foundation
import AtomicGraphics
import AtomicCoreText

/// How the text of a control is measured, cut to its width and drawn, as AppKit's text field cell does on macOS 15,
/// with the lines of AtomicCoreText.
///
/// What was measured on the Mac, and is kept here:
/// - A line of the font of the system is as high as macOS 15 makes it for each whole size (mostly the rounded
///   ascent plus the descent, rounded up: 13 points give 13 + 2.74 → 16); other fonts add the ascent, the descent
///   and the leading, each rounded, as TextKit does.
/// - The baseline is the rounded ascent below the top of the text (the system font at 9 points has it at 10).
/// - The text starts 2 points in from each side of where the cell puts it, and a truncated text fits the width less
///   those 4 points.
/// - Truncating keeps the most characters that fit with the ellipsis, drops the spaces next to it, and in the middle
///   keeps one more character at the end than at the start when their number is odd.
enum ControlText {
    /// The room the text keeps on each side of the place the cell gives it.
    static let padding: Double = 2

    /// The ellipsis that stands for what truncation leaves out.
    static let ellipsis = "\u{2026}"

    /// Whether a font is the one of the system, whose Mac metrics the layout keeps so that views measure as on the
    /// Mac: Windows draws it with Segoe UI, whose ascent and descent are larger.
    static func isSystemFont(_ font: NSFont) -> Bool {
        font.fontName.hasPrefix(".AppleSystemUIFont") || font.fontName.hasPrefix(".SF")
    }

    /// The ascent and descent of a font as the layout uses them.
    static func metrics(of font: NSFont) -> (ascent: Double, descent: Double, leading: Double) {
        if isSystemFont(font) {
            // San Francisco's, as AppKit gives them: 0.9668 and 0.2109 of the size, no leading.
            return (font.pointSize * 0.966796875, font.pointSize * 0.2109375, 0)
        }
        return (Double(CTFontGetAscent(font)), Double(CTFontGetDescent(font)), Double(CTFontGetLeading(font)))
    }

    /// The heights of a line of the font of the system in a label of macOS 15, for the whole sizes from 6 points.
    /// They mostly are the rounded ascent and the descent, rounded up, but not all.
    static let systemLineHeights: [Double] = [
        8, 9, 10, 11, 13, 14, 15, 16, 17, 19, 19, 20, 21, 23, 24, 25, 26, 27, 28, 29, 30, 32, 33, 34, 35, 37, 38, 39,
        40, 41, 43, 44, 45, 46, 47,
    ]

    /// The baselines below the top of a label of macOS 15 in the font of the system, for the whole sizes from 6
    /// points: the rounded ascent, but at 9 points.
    static let systemBaselines: [Double] = [
        6, 7, 8, 10, 10, 11, 12, 13, 14, 15, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33,
        34, 35, 36, 37, 38, 39,
    ]

    /// Where a whole size of the font of the system falls in the measured tables.
    private static func measuredIndex(of font: NSFont) -> Int? {
        let size = Double(font.pointSize)
        guard isSystemFont(font), size == size.rounded(), size >= 6, size < 6 + Double(systemLineHeights.count) else {
            return nil
        }
        return Int(size) - 6
    }

    /// The height of one line of text in a font.
    static func lineHeight(of font: NSFont) -> Double {
        if let index = measuredIndex(of: font) { return systemLineHeights[index] }
        let metrics = metrics(of: font)
        if isSystemFont(font) { return (metrics.ascent.rounded() + metrics.descent).rounded(.up) }
        return metrics.ascent.rounded() + metrics.descent.rounded() + metrics.leading.rounded()
    }

    /// How far the baseline of the first line is below the top of the text.
    static func baseline(of font: NSFont) -> Double {
        if let index = measuredIndex(of: font) { return systemBaselines[index] }
        return metrics(of: font).ascent.rounded()
    }

    /// The typographic width of a text on one line.
    static func width(of text: NSAttributedString) -> Double {
        guard text.length > 0 else { return 0 }
        return Double(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(text), nil, nil, nil))
    }

    /// The text as it fits `width` with the given rule: the whole text when it fits, or when the rule does not
    /// truncate; otherwise cut at the head, the middle or the tail, with an ellipsis where it was cut.
    static func truncated(_ text: NSAttributedString, toWidth width: Double, mode: NSLineBreakMode) -> NSAttributedString {
        switch mode {
        case .byTruncatingHead, .byTruncatingMiddle, .byTruncatingTail: break
        default: return text
        }
        guard text.length > 0, self.width(of: text) > width else { return text }
        let characters = Array(text.string.indices)
        let count = characters.count
        let string = text.string
        // Keeps `start` characters from the start and `end` from the end, with the ellipsis between them.
        func candidate(start: Int, end: Int) -> NSAttributedString {
            let result = NSMutableAttributedString(string: "")
            let head = string.startIndex..<(start < count ? characters[start] : string.endIndex)
            let tail = (count - end < count ? characters[count - end] : string.endIndex)..<string.endIndex
            let headText = trimmed(text, NSRange(head, in: string), atEnd: true)
            let tailText = trimmed(text, NSRange(tail, in: string), atEnd: false)
            result.append(headText)
            // The ellipsis takes the attributes of the character next to it.
            let source = NSRange(head, in: string).length > 0 ? NSRange(head, in: string).upperBound - 1
                : NSRange(tail, in: string).location
            let attributes = source < text.length ? text.attributes(at: max(0, source), effectiveRange: nil)
                : text.attributes(at: 0, effectiveRange: nil)
            result.append(NSAttributedString(string: ellipsis, attributes: attributes))
            result.append(tailText)
            return result
        }
        func fits(_ kept: Int) -> NSAttributedString? {
            let made: NSAttributedString
            switch mode {
            case .byTruncatingHead: made = candidate(start: 0, end: kept)
            case .byTruncatingTail: made = candidate(start: kept, end: 0)
            default: made = candidate(start: kept / 2, end: kept - kept / 2)
            }
            return self.width(of: made) <= width ? made : nil
        }
        // The widths grow with the characters kept, so the most that fit are found by halving.
        var low = 0, high = count - 1
        var best = fits(0) ?? candidate(start: 0, end: 0)
        while low <= high {
            let middle = (low + high) / 2
            if let made = fits(middle) {
                best = made
                low = middle + 1
            } else {
                high = middle - 1
            }
        }
        return best
    }

    /// Part of a text without the white space at the end that meets the ellipsis.
    private static func trimmed(_ text: NSAttributedString, _ range: NSRange, atEnd: Bool) -> NSAttributedString {
        var range = range
        let units = text.string.utf16
        func isSpace(_ offset: Int) -> Bool {
            let unit = units[units.index(units.startIndex, offsetBy: offset)]
            return unit == 0x20 || unit == 0x09 || unit == 0xA0
        }
        if atEnd {
            while range.length > 0, isSpace(range.upperBound - 1) { range.length -= 1 }
        } else {
            while range.length > 0, isSpace(range.location) {
                range.location += 1
                range.length -= 1
            }
        }
        return text.attributedSubstring(from: range)
    }

    /// The text with the font, color and paragraph style it lacks taken from the control, and its colors as they are
    /// drawn: in the look of the view, and, on the accent color of a selected row, the label colors in white as
    /// AppKit draws them.
    static func displayed(_ text: NSAttributedString, font: NSFont, color: NSColor, dark: Bool,
                          emphasized: Bool) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: text)
        let whole = NSRange(location: 0, length: result.length)
        var missingFont: [NSRange] = [], missingColor: [NSRange] = []
        var colors: [(NSRange, NSColor)] = []
        result.enumerateAttributes(in: whole) { attributes, range, _ in
            if attributes[.font] == nil { missingFont.append(range) }
            if let own = attributes[.foregroundColor] as? NSColor {
                colors.append((range, own))
            } else {
                missingColor.append(range)
            }
        }
        for range in missingFont { result.addAttribute(.font, value: font, range: range) }
        for range in missingColor { colors.append((range, color)) }
        for (range, value) in colors {
            result.addAttribute(.foregroundColor, value: drawn(value, dark: dark, emphasized: emphasized), range: range)
        }
        return result
    }

    /// A color as it is drawn: white for the label colors on the accent color, and in the look of the view.
    static func drawn(_ color: NSColor, dark: Bool, emphasized: Bool) -> NSColor {
        if emphasized {
            // Measured on macOS 15 in an emphasized table cell: label colors turn white, the secondary one a little
            // see-through; colors of the app stay as they are.
            if color == .labelColor || color == .controlTextColor || color == .textColor { return .white }
            if color == .secondaryLabelColor { return NSColor(white: 1, alpha: 0.7) }
        }
        return color.resolved(dark: dark)
    }

    /// Draws one line of text with its baseline at `baseline`, starting at `x`, in the coordinates of a view whose
    /// origin is at the top.
    static func draw(_ text: NSAttributedString, x: Double, baseline: Double, in context: AtomicGraphics.CGContext) {
        guard text.length > 0 else { return }
        let line = CTLineCreateWithAttributedString(text)
        context.saveGState()
        context.textMatrix = AtomicGraphics.CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = AtomicGraphics.CGPoint(x: x, y: baseline)
        CTLineDraw(line, context)
        context.restoreGState()
    }

    /// The lines a text breaks into to fit `width`, by words or by characters.
    static func lines(of text: NSAttributedString, width: Double, byCharacters: Bool) -> [NSAttributedString] {
        guard text.length > 0, width > 0 else { return [text] }
        let typesetter = CTTypesetterCreateWithAttributedString(text)
        var lines: [NSAttributedString] = []
        var start = 0
        while start < text.length {
            var length = byCharacters
                ? CTTypesetterSuggestClusterBreak(typesetter, start, width)
                : CTTypesetterSuggestLineBreak(typesetter, start, width)
            if length <= 0 { length = 1 }
            length = min(length, text.length - start)
            lines.append(text.attributedSubstring(from: NSRange(location: start, length: length)))
            start += length
        }
        return lines
    }
}
#endif
