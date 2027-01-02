#if !canImport(AppKit)
import Foundation
import Testing
import AtomicGraphics
@testable import AtomicKitPortable
import AtomicKit

// What AppKit and CoreText do together when an editor draws a line of text, on Windows, where `import AtomicKit`
// brings AtomicCoreText. Each test mirrors the one of the same name in
// `Tests/AtomicKitNativeMacTests/NativeMacCoreTextTests.swift` and expects the same; only the helpers at the top
// differ. The fonts differ (Menlo there, Cascadia Mono or Consolas here), so what is compared is where the ink falls
// against the metrics each font gives.

// MARK: Helpers of Windows

// Foundation of Windows has NSPoint, NSSize and NSRect of its own, so in type position they are written AtomicKit's.
typealias NSPoint = AtomicKitPortable.NSPoint
typealias NSSize = AtomicKitPortable.NSSize
typealias NSRect = AtomicKitPortable.NSRect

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

/// Draws a view and what it holds into a picture on white, as a window shows it.
@MainActor func renderOnWhite(_ view: NSView) -> TextPicture {
    let width = Int(view.bounds.width), height = Int(view.bounds.height)
    let target = SoftwarePixelBufferRenderTarget(width: width, height: height)
    target.beginDraw()
    target.clear(color: CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    view.display(view.bounds, in: target)
    _ = target.endDraw()
    var rgba = [UInt8](repeating: 0, count: width * height * 4)
    for (i, value) in target.pixels.enumerated() {
        rgba[i * 4] = UInt8((value >> 16) & 0xFF)
        rgba[i * 4 + 1] = UInt8((value >> 8) & 0xFF)
        rgba[i * 4 + 2] = UInt8(value & 0xFF)
        rgba[i * 4 + 3] = UInt8((value >> 24) & 0xFF)
    }
    return TextPicture(width: width, height: height, rgba: rgba)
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
@Suite("CoreTextAppKitAPI", .serialized)
struct CoreTextAppKitAPITests {
    /// Mirrors `NativeMacCoreTextTests.attributeKeysHaveTheValuesOfAppKit`.
    @Test func attributeKeysHaveTheValuesOfAppKit() {
        let keys: [NSAttributedString.Key] = [.font, .foregroundColor, .kern, .ligature, .backgroundColor, .underlineStyle,
                                              .underlineColor, .paragraphStyle, .baselineOffset]
        #expect(keys.map(\.rawValue) == ["NSFont", "NSColor", "NSKern", "NSLigature", "NSBackgroundColor", "NSUnderline",
                                         "NSUnderlineColor", "NSParagraphStyle", "NSBaselineOffset"])
    }

    /// Mirrors `NativeMacCoreTextTests.aLineOfAnNSFontKeepsItsAttributes`.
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

    /// Mirrors `NativeMacCoreTextTests.theFontCoreTextTakesForMissingCharactersIsAnNSFont`.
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

    /// Mirrors `NativeMacCoreTextTests.aLineDrawnInAFlippedViewStandsOnItsBaseline`.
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

    // MARK: Only on Windows

    /// NSFont keeps what it had before it was a CTFont: the name, size, weight and traits it was asked for.
    @Test func anNSFontIsACTFontAndKeepsItsRequest() {
        let font = NSFont(name: "Helvetica", size: 14, weight: .bold, isBold: true, isItalic: true)
        let asCoreText: CTFont = font
        #expect(CTFontGetSize(asCoreText) == 14)
        #expect(font.fontName == "Helvetica" && font.weight == .bold && font.isBold && font.isItalic)
        #expect(NSFont.systemFont(ofSize: 13, weight: .semibold).weight == .semibold)
        #expect(NSFont.systemFont(ofSize: 13) === NSFont.systemFont(ofSize: 13))
        #expect(NSFont.boldSystemFont(ofSize: 13).isBold)
        #expect(NSFont.monospacedSystemFont(ofSize: 12, weight: .regular).isFixedPitch)
        #expect(font.ascender > 0 && font.descender < 0)
        #expect(ObjectIdentifier(CTFont.fontClass) == ObjectIdentifier(NSFont.self))
        #expect(CTFontCreateWithName("Menlo" as CFString, 12, nil) is NSFont)
    }
}
#endif
