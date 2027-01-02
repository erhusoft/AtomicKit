#if !canImport(AppKit)
import Foundation
import Testing
import AtomicGraphics
@testable import AtomicKitPortable
import AtomicKit

// How text fields and image views measure and draw on Windows. Each test mirrors the one of the same name in
// `Tests/AtomicKitNativeMacTests/NativeMacTextFieldTests.swift`, measured with AppKit on macOS 15, and expects the
// same; only the helpers at the top differ. The fonts differ (Segoe UI here, San Francisco there), so widths are
// compared against the width each platform measures for the same text, and the truncated strings against the rule
// applied to those widths. The pictures here have no antialiasing.

// MARK: Helpers of Windows

/// Draws a view into a picture on the given background, in the light or the dark look.
@MainActor func render(_ view: NSView, on background: (Double, Double, Double), dark: Bool = false) -> TextPicture {
    view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    let width = Int(view.bounds.width), height = Int(view.bounds.height)
    let target = SoftwarePixelBufferRenderTarget(width: width, height: height)
    target.beginDraw()
    target.clear(color: CGColor(red: background.0, green: background.1, blue: background.2, alpha: 1))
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

/// The components of a color as it is drawn in the light or the dark look.
@MainActor func components(_ color: NSColor, dark: Bool) -> [Double] {
    let drawn = color.resolved(dark: dark)
    return [drawn.redComponent, drawn.greenComponent, drawn.blueComponent, drawn.alphaComponent]
}

/// The typographic width of a text on one line, as AtomicCoreText measures it.
func lineWidth(_ text: String, _ font: NSFont) -> Double {
    guard !text.isEmpty else { return 0 }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
    return Double(CTLineGetTypographicBounds(line, nil, nil, nil))
}

/// Writes a picture as a PNG named with `-windows` into the folder `ATOMIC_KIT_SHOTS` names, when it names one.
func saveShot(_ picture: TextPicture, _ name: String) {
    guard let folder = ProcessInfo.processInfo.environment["ATOMIC_KIT_SHOTS"] else { return }
    let url = URL(fileURLWithPath: folder).appendingPathComponent(name + "-windows.png")
    try? PNGFile.data(of: picture).write(to: url)
}

/// A PNG of eight bits per component, its image data kept in stored blocks of zlib, which need no compressor.
enum PNGFile {
    static func data(of picture: TextPicture) -> Data {
        var raw = [UInt8]()
        raw.reserveCapacity((picture.width * 4 + 1) * picture.height)
        for row in 0..<picture.height {
            raw.append(0)
            raw.append(contentsOf: picture.rgba[(row * picture.width * 4)..<((row + 1) * picture.width * 4)])
        }
        var header = [UInt8]()
        header += bigEndian(UInt32(picture.width)) + bigEndian(UInt32(picture.height))
        header += [8, 6, 0, 0, 0]
        var file: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        file += chunk("IHDR", header) + chunk("IDAT", zlibStored(raw)) + chunk("IEND", [])
        return Data(file)
    }

    private static func bigEndian(_ value: UInt32) -> [UInt8] {
        [UInt8(value >> 24), UInt8((value >> 16) & 0xFF), UInt8((value >> 8) & 0xFF), UInt8(value & 0xFF)]
    }

    private static func chunk(_ type: String, _ body: [UInt8]) -> [UInt8] {
        let typed = Array(type.utf8) + body
        return bigEndian(UInt32(body.count)) + typed + bigEndian(crc32(typed))
    }

    private static func zlibStored(_ bytes: [UInt8]) -> [UInt8] {
        var out: [UInt8] = [0x78, 0x01]
        var offset = 0
        repeat {
            let count = min(65535, bytes.count - offset)
            let last: UInt8 = offset + count == bytes.count ? 1 : 0
            out += [last, UInt8(count & 0xFF), UInt8(count >> 8), UInt8(~count & 0xFF), UInt8((~count >> 8) & 0xFF)]
            out += bytes[offset..<(offset + count)]
            offset += count
        } while offset < bytes.count
        var a: UInt32 = 1, b: UInt32 = 0
        for byte in bytes {
            a = (a + UInt32(byte)) % 65521
            b = (b + a) % 65521
        }
        return out + bigEndian(b << 16 | a)
    }

    private static func crc32(_ bytes: [UInt8]) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in bytes {
            crc ^= UInt32(byte)
            for _ in 0..<8 { crc = crc & 1 == 1 ? (crc >> 1) ^ 0xEDB8_8320 : crc >> 1 }
        }
        return ~crc
    }
}

let systemFontName = ".AppleSystemUIFont"

// MARK: Shared test data

/// The text a truncating field shows in `available` points, by the rule measured on macOS 15: the most characters
/// that fit with the ellipsis, the spaces next to it dropped; in the middle, one more from the end when odd.
func expectedTruncation(_ text: String, available: Double, mode: NSLineBreakMode, font: NSFont) -> String {
    guard lineWidth(text, font) > available else { return text }
    let characters = Array(text)
    func made(_ kept: Int) -> String {
        let (start, end): (Int, Int) = switch mode {
        case .byTruncatingHead: (0, kept)
        case .byTruncatingTail: (kept, 0)
        default: (kept / 2, kept - kept / 2)
        }
        var head = String(characters[0..<start]), tail = String(characters[(characters.count - end)...])
        while head.last == " " { head.removeLast() }
        while tail.first == " " { tail.removeFirst() }
        return head + "\u{2026}" + tail
    }
    var best = made(0)
    for kept in 1..<characters.count where lineWidth(made(kept), font) <= available { best = made(kept) }
    return best
}

@MainActor func label(_ text: String, width: Double, mode: NSLineBreakMode) -> NSTextField {
    let field = NSTextField(labelWithString: text)
    field.lineBreakMode = mode
    field.frame = NSRect(x: 0, y: 0, width: width, height: 16)
    return field
}

/// A cell of a file navigator: a folder symbol and a label that truncates in the middle, with the frames of views
/// that are not flipped, 22 points high.
@MainActor func navigatorCell(tint: NSColor? = nil) -> NSTableCellView {
    let cell = NSTableCellView(frame: NSRect(x: 0, y: 0, width: 180, height: 22))
    let icon = NSImageView(frame: NSRect(x: 3, y: 3, width: 18, height: 16))
    icon.image = NSImage(systemSymbolName: "folder", accessibilityDescription: nil)
    icon.symbolConfiguration = .init(pointSize: 13, weight: .regular, scale: .medium)
    icon.contentTintColor = tint
    let text = NSTextField(frame: NSRect(x: 24, y: 3, width: 150, height: 16))
    text.drawsBackground = false
    text.isBordered = false
    text.isEditable = false
    text.isSelectable = false
    text.font = .labelFont(ofSize: 13)
    text.lineBreakMode = .byTruncatingMiddle
    text.stringValue = "ProjectNavigatorViewController.swift"
    cell.addSubview(icon)
    cell.addSubview(text)
    cell.imageView = icon
    cell.textField = text
    return cell
}

/// The brightest and darkest pixels inside a rectangle given from the top, by the sum of their components.
func extremes(_ picture: TextPicture, x: Range<Int>, y: Range<Int>) -> (dark: [Int], bright: [Int]) {
    var dark = [255, 255, 255], bright = [0, 0, 0]
    for row in y {
        for column in x {
            let p = picture.pixel(column, row)
            if p.red + p.green + p.blue < dark.reduce(0, +) { dark = [p.red, p.green, p.blue] }
            if p.red + p.green + p.blue > bright.reduce(0, +) { bright = [p.red, p.green, p.blue] }
        }
    }
    return (dark, bright)
}

/// The pixel that differs most from the background inside a rectangle given from the top.
func strongest(_ picture: TextPicture, x: Range<Int>, y: Range<Int>, background: [Int]) -> [Int] {
    var best = background, distance = -1
    for row in y {
        for column in x {
            let p = picture.pixel(column, row)
            let d = abs(p.red - background[0]) + abs(p.green - background[1]) + abs(p.blue - background[2])
            if d > distance { (best, distance) = ([p.red, p.green, p.blue], d) }
        }
    }
    return best
}

@MainActor
@Suite("TextFieldAppKitAPI")
struct TextFieldAppKitAPITests {
    // Mirrors NativeMacTextFieldTests.aLabelHasNoBezelAndClipsItsTextInTheLabelColor.
    @Test func aLabelHasNoBezelAndClipsItsTextInTheLabelColor() {
        let field = NSTextField(labelWithString: "Hello")
        #expect(!field.isBezeled && !field.isBordered && !field.drawsBackground)
        #expect(!field.isEditable && !field.isSelectable)
        #expect(field.textColor == .labelColor)
        #expect(field.lineBreakMode == .byClipping)
        #expect(field.alignment == .natural)
        #expect(field.font?.fontName == systemFontName && field.font?.pointSize == 13)
        #expect(field.isFlipped)
    }

    // Mirrors NativeMacTextFieldTests.aFieldMadeWithAFrameIsBezeledAndEditable.
    @Test func aFieldMadeWithAFrameIsBezeledAndEditable() {
        let field = NSTextField(frame: .zero)
        #expect(field.isBezeled && !field.isBordered && field.drawsBackground)
        #expect(field.isEditable && field.isSelectable)
        #expect(field.textColor == .controlTextColor)
        #expect(field.backgroundColor == .textBackgroundColor)
        #expect(field.lineBreakMode == .byWordWrapping)
        #expect(field.alignment == .left)
        #expect(field.font?.fontName == systemFontName && field.font?.pointSize == 13)
    }

    // Mirrors NativeMacTextFieldTests.aBezelAndABorderExcludeEachOther.
    @Test func aBezelAndABorderExcludeEachOther() {
        let field = NSTextField(frame: .zero)
        field.isBordered = false
        #expect(!field.isBezeled)
        let other = NSTextField(frame: .zero)
        other.isBordered = true
        #expect(!other.isBezeled)
        other.isBezeled = true
        #expect(!other.isBordered)
    }

    // Mirrors NativeMacTextFieldTests.alignmentsHaveTheRawValuesOfTheMac.
    @Test func alignmentsHaveTheRawValuesOfTheMac() {
        #expect(NSTextAlignment.left.rawValue == 0)
        #expect(NSTextAlignment.center.rawValue == 1)
        #expect(NSTextAlignment.right.rawValue == 2)
        #expect(NSTextAlignment.justified.rawValue == 3)
        #expect(NSTextAlignment.natural.rawValue == 4)
    }

    // Mirrors NativeMacTextFieldTests.aLabelAsksForItsTextRoundedUpWithItsPadding.
    @Test func aLabelAsksForItsTextRoundedUpWithItsPadding() {
        for text in ["Hello", "HHH", "a", ""] {
            let field = NSTextField(labelWithString: text)
            let width = lineWidth(text, field.font!)
            #expect(Double(field.intrinsicContentSize.width) == (width + 4).rounded(.up) - 4, "\(text)")
            #expect(field.intrinsicContentSize.height == 16)
            #expect(abs(field.sizeThatFits(NSSize(width: 300, height: 100)).width - (width + 4)) < 0.01)
            #expect(field.sizeThatFits(NSSize(width: 300, height: 100)).height == 16)
            #expect(field.alignmentRectInsets.left == 2 && field.alignmentRectInsets.right == 2)
            #expect(field.alignmentRectInsets.top == 0 && field.alignmentRectInsets.bottom == 0)
            #expect(field.firstBaselineOffsetFromTop == 13)
            #expect(field.lastBaselineOffsetFromBottom == 3)
        }
        #expect(NSTextField(labelWithString: "Hello").sizeThatFits(NSSize(width: 10, height: 100)).width == 10)
    }

    // Mirrors NativeMacTextFieldTests.theLinesOfTheFontOfTheSystemHaveTheHeightsOfTheMac.
    @Test func theLinesOfTheFontOfTheSystemHaveTheHeightsOfTheMac() {
        // Not quite a rule of the metrics (9 points has its baseline at 10; from 24 points some lines are a point
        // shorter than rounding up gives): AtomicKit keeps the heights measured for whole sizes from 6 to 40.
        let heights: [Double: Double] = [8: 10, 9: 11, 10: 13, 11: 14, 12: 15, 13: 16, 14: 17, 15: 19, 16: 19, 20: 24,
                                         24: 28, 25: 29, 32: 38, 40: 47]
        let baselines: [Double: Double] = [8: 8, 9: 10, 10: 10, 11: 11, 12: 12, 13: 13, 14: 14, 15: 15, 16: 15, 20: 19,
                                           24: 23, 25: 24, 32: 31, 40: 39]
        for (size, height) in heights {
            let field = NSTextField(labelWithString: "Hello")
            field.font = .systemFont(ofSize: size)
            #expect(Double(field.intrinsicContentSize.height) == height, "\(size)")
            #expect(Double(field.firstBaselineOffsetFromTop) == baselines[size], "\(size)")
        }
    }

    // Mirrors NativeMacTextFieldTests.fieldsToTypeInAskForNoWidth.
    @Test func fieldsToTypeInAskForNoWidth() {
        let bezeled = NSTextField(string: "HHH")
        #expect(bezeled.intrinsicContentSize == NSSize(width: NSView.noIntrinsicMetric, height: 21))
        #expect(bezeled.alignmentRectInsets.left == 0 && bezeled.alignmentRectInsets.right == 0)
        #expect(Double(bezeled.sizeThatFits(NSSize(width: 300, height: 100)).width)
                    == (lineWidth("HHH", bezeled.font!) + 8).rounded(.up))
        bezeled.frame = NSRect(x: 0, y: 0, width: 60, height: 25)
        #expect(bezeled.firstBaselineOffsetFromTop == 16 && bezeled.lastBaselineOffsetFromBottom == 5)
        // Once the app gives a bezeled field a font, even the one it had, it says its baseline is a point higher.
        bezeled.font = .systemFont(ofSize: 13)
        #expect(bezeled.firstBaselineOffsetFromTop == 15 && bezeled.lastBaselineOffsetFromBottom == 6)

        let bordered = NSTextField(string: "HHH")
        bordered.isBordered = true
        #expect(bordered.intrinsicContentSize == NSSize(width: NSView.noIntrinsicMetric, height: 20))
        bordered.frame = NSRect(x: 0, y: 0, width: 60, height: 25)
        #expect(bordered.firstBaselineOffsetFromTop == 16 && bordered.lastBaselineOffsetFromBottom == 4)

        let plain = NSTextField(frame: .zero)
        plain.isBordered = false
        plain.drawsBackground = false
        plain.stringValue = "HHH"
        #expect(plain.intrinsicContentSize == NSSize(width: NSView.noIntrinsicMetric, height: 16))
        plain.isEditable = false
        #expect(Double(plain.intrinsicContentSize.width) == (lineWidth("HHH", plain.font!) + 4).rounded(.up) - 4)
    }

    // Mirrors NativeMacTextFieldTests.settingTheStringDropsTheAttributesTheTextBrought.
    @Test func settingTheStringDropsTheAttributesTheTextBrought() {
        let field = NSTextField(labelWithString: "Hi")
        let keys = Set(field.attributedStringValue.attributes(at: 0, effectiveRange: nil).keys)
        #expect(keys.isSuperset(of: [.font, .foregroundColor, .paragraphStyle]))
        let style = field.attributedStringValue.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
        #expect(style?.alignment == .natural && style?.lineBreakMode == .byClipping)
        field.attributedStringValue = NSAttributedString(string: "abc", attributes: [.foregroundColor: NSColor.red])
        #expect(field.stringValue == "abc")
        #expect(field.textColor == .labelColor)
        field.stringValue = "xyz"
        let color = field.attributedStringValue.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor
        #expect(color == .labelColor)
    }

    // Mirrors NativeMacTextFieldTests.aTruncatedLabelShowsTheMostCharactersThatFitWithTheEllipsis.
    @Test func aTruncatedLabelShowsTheMostCharactersThatFitWithTheEllipsis() {
        let cases: [(String, Double, NSLineBreakMode)] = [
            ("ProjectNavigatorViewController.swift", 40, .byTruncatingTail),
            ("ProjectNavigatorViewController.swift", 100, .byTruncatingTail),
            ("ProjectNavigatorViewController.swift", 100, .byTruncatingMiddle),
            ("README.md", 60, .byTruncatingMiddle),
            ("ProjectNavigatorViewController.swift", 30, .byTruncatingHead),
            ("README.md", 40, .byTruncatingHead),
        ]
        // Not covered, because AppKit strays from the rule there: "README.md" in the middle in 30 points shows only
        // "…" though "…d" fits, "abcdef" in 26 shows "a…", and "Open Recent Files" at its tail in 60 points draws
        // "Open R…" with other spacing than the same string drawn whole.
        for (text, width, mode) in cases {
            let truncated = label(text, width: width, mode: mode)
            let expected = expectedTruncation(text, available: width - 4, mode: mode, font: truncated.font!)
            let drawn = render(truncated, on: (1, 1, 1))
            let reference = render(label(expected, width: width, mode: .byClipping), on: (1, 1, 1))
            let same = drawn.rgba == reference.rgba
            #expect(same, "\(text) \(width) \(mode.rawValue) → \(expected)")
        }
    }

    // Mirrors NativeMacTextFieldTests.theTextColorsOfTheSystemInTheLightAndTheDark.
    @Test func theTextColorsOfTheSystemInTheLightAndTheDark() {
        let expected: [(NSColor, [Double], [Double])] = [
            (.labelColor, [0, 0, 0, 0.847], [1, 1, 1, 0.847]),
            (.controlTextColor, [0, 0, 0, 0.847], [1, 1, 1, 0.847]),
            (.secondaryLabelColor, [0, 0, 0, 0.498], [1, 1, 1, 0.549]),
            (.tertiaryLabelColor, [0, 0, 0, 0.259], [1, 1, 1, 0.247]),
            (.textColor, [0, 0, 0, 1], [1, 1, 1, 1]),
            (.textBackgroundColor, [1, 1, 1, 1], [0.118, 0.118, 0.118, 1]),
            (.placeholderTextColor, [0, 0, 0, 0.247], [1, 1, 1, 0.247]),
            (.disabledControlTextColor, [0, 0, 0, 0.247], [1, 1, 1, 0.247]),
            (.alternateSelectedControlTextColor, [1, 1, 1, 1], [1, 1, 1, 1]),
        ]
        for (color, light, dark) in expected {
            for (measured, wanted) in [(components(color, dark: false), light), (components(color, dark: true), dark)] {
                #expect(zip(measured, wanted).allSatisfy { abs($0 - $1) < 0.003 }, "\(color) \(measured)")
            }
        }
    }

    // Mirrors NativeMacTextFieldTests.onTheAccentColorOfASelectedRowLabelColorsTurnWhite.
    @Test func onTheAccentColorOfASelectedRowLabelColorsTurnWhite() {
        func sample(_ color: NSColor?, attributed: NSColor?, _ style: NSView.BackgroundStyle) -> [Int] {
            let cell = NSTableCellView(frame: NSRect(x: 0, y: 0, width: 60, height: 20))
            let text = NSTextField(labelWithString: "███")
            text.frame = NSRect(x: 0, y: 2, width: 60, height: 16)
            if let color { text.textColor = color }
            if let attributed {
                text.attributedStringValue = NSAttributedString(string: "███", attributes: [
                    .foregroundColor: attributed, .font: NSFont.systemFont(ofSize: 13),
                ])
            }
            cell.addSubview(text)
            cell.textField = text
            cell.backgroundStyle = style
            let p = render(cell, on: (0.5, 0.5, 0.5)).pixel(8, 10)
            return [p.red, p.green, p.blue]
        }
        #expect(sample(nil, attributed: nil, .normal).allSatisfy { $0 < 60 })
        #expect(sample(nil, attributed: nil, .emphasized).allSatisfy { $0 > 240 })
        #expect(sample(.secondaryLabelColor, attributed: nil, .normal).allSatisfy { $0 < 100 })
        #expect(sample(.secondaryLabelColor, attributed: nil, .emphasized).allSatisfy { $0 > 200 })
        #expect(sample(nil, attributed: .secondaryLabelColor, .emphasized).allSatisfy { $0 > 200 })
        let red = sample(nil, attributed: NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1), .emphasized)
        #expect(red[0] > 230 && red[1] < 40 && red[2] < 40)
    }

    // Mirrors NativeMacTextFieldTests.aSymbolIsDrawnInItsTintOrGrayAndWhiteOnTheAccentColor.
    @Test func aSymbolIsDrawnInItsTintOrGrayAndWhiteOnTheAccentColor() {
        func sample(_ tint: NSColor?, _ style: NSView.BackgroundStyle) -> [Int] {
            let cell = navigatorCell(tint: tint)
            cell.textField?.stringValue = ""
            cell.backgroundStyle = style
            return strongest(render(cell, on: (0.5, 0.5, 0.5)), x: 3..<21, y: 3..<19, background: [128, 128, 128])
        }
        let gray = sample(nil, .normal)
        #expect(gray.allSatisfy { $0 < 100 } && gray.max()! - gray.min()! < 10)
        let blue = sample(NSColor(srgbRed: 0, green: 0.478, blue: 1, alpha: 1), .normal)
        #expect(blue[2] > 230 && blue[0] < 40)
        #expect(sample(nil, .emphasized).allSatisfy { $0 > 240 })
        #expect(sample(NSColor(srgbRed: 0, green: 0.478, blue: 1, alpha: 1), .emphasized).allSatisfy { $0 > 240 })
    }

    /// A cell of a file navigator, selected and not, in the light and the dark; the pictures go to `ATOMIC_KIT_SHOTS`.
    // Mirrors NativeMacTextFieldTests.aNavigatorCellSelectedAndNot.
    @Test func aNavigatorCellSelectedAndNot() {
        let backgrounds: [(String, Bool, NSView.BackgroundStyle, (Double, Double, Double))] = [
            ("cell-light", false, .normal, (1, 1, 1)),
            ("cell-light-selected", false, .emphasized, (53 / 255, 122 / 255, 225 / 255)),
            ("cell-dark", true, .normal, (30 / 255, 30 / 255, 30 / 255)),
            ("cell-dark-selected", true, .emphasized, (46 / 255, 111 / 255, 212 / 255)),
        ]
        for (name, dark, style, background) in backgrounds {
            let cell = navigatorCell()
            cell.backgroundStyle = style
            let picture = render(cell, on: background, dark: dark)
            saveShot(picture, name)
            let back = [Int(background.0 * 255), Int(background.1 * 255), Int(background.2 * 255)]
            let text = strongest(picture, x: 26..<172, y: 3..<19, background: back)
            let icon = strongest(picture, x: 3..<21, y: 3..<19, background: back)
            if style == .emphasized || dark {
                #expect(text.allSatisfy { $0 > 200 }, "\(name) text \(text)")
                #expect(icon.allSatisfy { $0 > (style == .emphasized ? 220 : 110) }, "\(name) icon \(icon)")
            } else {
                #expect(text.allSatisfy { $0 < 60 }, "\(name) text \(text)")
                #expect(icon.allSatisfy { $0 < 150 }, "\(name) icon \(icon)")
            }
            // The label truncates in the middle: it shows its start and its end, not all of it.
            let expected = expectedTruncation("ProjectNavigatorViewController.swift", available: 146,
                                              mode: .byTruncatingMiddle, font: .labelFont(ofSize: 13))
            #expect(expected.hasPrefix("Project") && expected.hasSuffix(".swift") && expected.contains("\u{2026}"))
        }
    }
}
#endif
