#if canImport(AppKit)
import AppKit
import CoreText
import Foundation
import Testing

// What AppKit and CoreText do together when an editor draws a line of text, measured on the Mac.
// `Tests/AtomicKitTests/CoreTextAppKitAPITests.swift` runs the same checks against AtomicKit on Windows, where `import
// AtomicKit` brings AtomicCoreText; only the helpers at the top differ. The fonts differ (Menlo here, Cascadia Mono or
// Consolas there), so what is compared is where the ink falls against the metrics each font gives, not pixel counts.

// MARK: Helpers of the Mac

/// The pixels of a picture, from the top row down.
struct TextPicture {
    let width: Int, height: Int
    /// Red, green, blue and alpha of each pixel, not premultiplied.
    let rgba: [UInt8]

    func pixel(_ x: Int, _ y: Int) -> (red: Int, green: Int, blue: Int, alpha: Int) {
        let i = (y * width + x) * 4
        return (Int(rgba[i]), Int(rgba[i + 1]), Int(rgba[i + 2]), Int(rgba[i + 3]))
    }
}

/// Draws a view and what it holds into a picture of sRGB on white, as a window shows it.
@MainActor func renderOnWhite(_ view: NSView) -> TextPicture {
    let width = Int(view.bounds.width), height = Int(view.bounds.height)
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let graphics = NSGraphicsContext(cgContext: context, flipped: false)
    view.displayIgnoringOpacity(view.bounds, in: graphics)
    let bytes = UnsafeBufferPointer(start: context.data!.assumingMemoryBound(to: UInt8.self), count: width * height * 4)
    return TextPicture(width: width, height: height, rgba: Array(bytes))
}

// MARK: Shared test data

/// What CodeEditTextView does to draw one line: a flipped view whose `draw(_:)` takes the context of the current
/// graphics context, flips the text matrix so that glyphs stand up, and draws a CTLine at a baseline.
@MainActor final class LineView: NSView {
    let line: CTLine
    let origin: NSPoint
    init(_ line: CTLine, origin: NSPoint, size: NSSize) {
        self.line = line
        self.origin = origin
        super.init(frame: NSRect(origin: .zero, size: size))
    }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.textMatrix = .init(scaleX: 1, y: -1)
        context.textPosition = origin
        CTLineDraw(line, context)
        context.restoreGState()
    }
}

/// The box of the pixels that are not white, from the top: left, top, right and bottom edges.
func inkBox(_ picture: TextPicture) -> (minX: Int, minY: Int, maxX: Int, maxY: Int)? {
    var box: (minX: Int, minY: Int, maxX: Int, maxY: Int)?
    for y in 0..<picture.height {
        for x in 0..<picture.width {
            let p = picture.pixel(x, y)
            guard p.red + p.green + p.blue < 3 * 255 - 30 else { continue }
            if let b = box {
                box = (min(b.minX, x), min(b.minY, y), max(b.maxX, x + 1), max(b.maxY, y + 1))
            } else {
                box = (x, y, x + 1, y + 1)
            }
        }
    }
    return box
}

@MainActor
@Suite("NativeMacCoreText", .serialized)
struct NativeMacCoreTextTests {
    /// The keys of the attributes that editors put on text, with the values AppKit gives them.
    @Test func attributeKeysHaveTheValuesOfAppKit() {
        let keys: [NSAttributedString.Key] = [.font, .foregroundColor, .kern, .ligature, .backgroundColor, .underlineStyle,
                                              .underlineColor, .paragraphStyle, .baselineOffset]
        #expect(keys.map(\.rawValue) == ["NSFont", "NSColor", "NSKern", "NSLigature", "NSBackgroundColor", "NSUnderline",
                                         "NSUnderlineColor", "NSParagraphStyle", "NSBaselineOffset"])
    }

    /// A line made from a string with an NSFont and an NSColor has one run, whose attributes give back the NSFont and
    /// the NSColor; its width is that of the glyphs, as the font measures them.
    @Test func aLineOfAnNSFontKeepsItsAttributes() throws {
        let font = try #require(NSFont(name: "Menlo", size: 14))
        let red = NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
        let string = NSAttributedString(string: "HHHH", attributes: [.font: font, .foregroundColor: red, .kern: 0.0])
        let line = CTLineCreateWithAttributedString(string as CFAttributedString)
        let runs = try #require(CTLineGetGlyphRuns(line) as? [CTRun])
        #expect(runs.count == 1)
        let attributes = try #require(CTRunGetAttributes(runs[0]) as? [NSAttributedString.Key: Any])
        let runFont = try #require(attributes[.font] as? NSFont)
        #expect(runFont.pointSize == 14)
        #expect(attributes[.foregroundColor] as? NSColor == red)
        #expect(CTRunGetGlyphCount(runs[0]) == 4)
        let advance = font.advancement(forGlyph: font.glyph(withName: "H")).width
        #expect(advance > 0)
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        #expect(abs(width - 4 * advance) < 0.01)
        #expect(font.isFixedPitch)
    }

    /// A character the font lacks goes in a run of its own, whose font CoreText took by itself, and is an NSFont too,
    /// as the terminal takes it with `as! NSFont`.
    @Test func theFontCoreTextTakesForMissingCharactersIsAnNSFont() throws {
        let font = try #require(NSFont(name: "Menlo", size: 14))
        let string = NSAttributedString(string: "a日b", attributes: [.font: font])
        let line = CTLineCreateWithAttributedString(string)
        let runs = try #require(CTLineGetGlyphRuns(line) as? [CTRun])
        #expect(runs.count == 3)
        for run in runs {
            let attributes = try #require(CTRunGetAttributes(run) as? [NSAttributedString.Key: Any])
            #expect(attributes[.font] is NSFont)
        }
        let middle = try #require(CTRunGetAttributes(runs[1]) as? [NSAttributedString.Key: Any])
        #expect((middle[.font] as? NSFont)?.pointSize == 14)
    }

    /// Drawn with `CTLineDraw` into the context of the current graphics context inside `draw(_:)` of a flipped view,
    /// the line stands upright on its baseline, starts at the text position, and is painted in its NSColor.
    @Test func aLineDrawnInAFlippedViewStandsOnItsBaseline() throws {
        let font = try #require(NSFont(name: "Menlo", size: 14))
        let red = NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
        let string = NSAttributedString(string: "HHHH", attributes: [.font: font, .foregroundColor: red])
        let line = CTLineCreateWithAttributedString(string as CFAttributedString)
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        let view = LineView(line, origin: NSPoint(x: 10, y: 30), size: NSSize(width: 80, height: 40))
        let picture = renderOnWhite(view)
        let box = try #require(inkBox(picture))
        // The capitals go from the baseline up to the height of capitals, inside the width of the line.
        #expect(abs(Double(box.maxY) - 30) <= 1)
        #expect(abs(Double(box.minY) - (30 - font.capHeight)) <= 1)
        #expect(box.minX >= 10)
        #expect(Double(box.maxX) <= 10 + width + 1)
        #expect(Double(box.maxX) >= 10 + width - 3)
        // Where the glyphs cover a pixel whole it is the color of the string.
        var solid = 0
        for y in box.minY..<box.maxY {
            for x in box.minX..<box.maxX {
                let p = picture.pixel(x, y)
                if p.green < 10 && p.blue < 10 {
                    #expect(p.red > 245)
                    solid += 1
                }
            }
        }
        #expect(solid > 20)
    }
}
#endif
