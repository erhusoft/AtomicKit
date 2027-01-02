import Foundation
import AtomicGraphics
#if canImport(CoreGraphics)
import CoreGraphics
#endif
#if canImport(AppKit)
import AppKit
#endif

// MARK: - NSFont

#if canImport(AppKit)
/// The representation of a font in an app (`AppKit.NSFont`). On Windows it is a CTFont (`NSFont.swift`).
public final class NSFont: @unchecked Sendable {
    public enum Weight: Double, Sendable, Equatable {
        case ultraLight = -0.8
        case thin = -0.6
        case light = -0.4
        case regular = 0.0
        case medium = 0.23
        case semibold = 0.3
        case bold = 0.4
        case heavy = 0.56
        case black = 0.62
    }

    public let fontName: String
    public let pointSize: Double
    public let weight: Weight
    public let isBold: Bool
    public let isItalic: Bool

    #if canImport(AppKit)
    public let nativeFont: AppKit.NSFont
    #endif

    public init(
        name: String,
        size: Double,
        weight: Weight = .regular,
        isBold: Bool = false,
        isItalic: Bool = false
    ) {
        self.fontName = name
        self.pointSize = size
        self.weight = weight
        self.isBold = isBold
        self.isItalic = isItalic
        #if canImport(AppKit)
        let base = AppKit.NSFont(name: name, size: size)
            ?? AppKit.NSFont.systemFont(ofSize: size, weight: isBold ? .bold : Self.nativeWeight(weight))
        var traits = base.fontDescriptor.symbolicTraits
        if isBold { traits.insert(.bold) }
        if isItalic { traits.insert(.italic) }
        self.nativeFont = AppKit.NSFont(descriptor: base.fontDescriptor.withSymbolicTraits(traits), size: size) ?? base
        #endif
    }

    public static func systemFont(ofSize fontSize: Double, weight: Weight = .regular) -> NSFont {
        NSFont(name: ".AppleSystemUIFont", size: fontSize, weight: weight, isBold: weight == .bold)
    }

    #if canImport(AppKit)
    private static func nativeWeight(_ weight: Weight) -> AppKit.NSFont.Weight {
        switch weight {
        case .ultraLight: return .ultraLight
        case .thin: return .thin
        case .light: return .light
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        case .heavy: return .heavy
        case .black: return .black
        }
    }
    #endif
}
#endif

// MARK: - NSImage

/// A high-level interface for manipulating image data (`AppKit.NSImage`).
public final class NSImage: @unchecked Sendable {
    public var size: NSSize

    #if canImport(AppKit)
    public let nativeImage: AppKit.NSImage?
    #else
    var systemSymbolName: String?
    /// The size and weight the symbol was asked for, and its color when it has one of its own.
    var symbolPointSize: Double = 0
    var symbolWeight: Double = 400
    var symbolColor: NSColor?
    /// The pixels, from the top: red, green, blue and alpha of each, not premultiplied.
    public private(set) var pixels: [UInt8] = []
    public private(set) var pixelsWide = 0
    public private(set) var pixelsHigh = 0
    /// The image as Direct2D draws it, made once.
    public private(set) lazy var drawing: D2DImage? = D2DImage(pixels: pixels, width: pixelsWide, height: pixelsHigh)

    /// An image made of its pixels.
    public init(pixels: [UInt8], pixelsWide: Int, pixelsHigh: Int, size: NSSize) {
        precondition(pixels.count == pixelsWide * pixelsHigh * 4)
        self.size = size
        self.pixels = pixels
        self.pixelsWide = pixelsWide
        self.pixelsHigh = pixelsHigh
    }

    /// Whether only the shape of the image counts, and the views draw it in the foreground color
    /// (`AppKit.NSImage.isTemplate`).
    public var isTemplate = false
    /// A description of the image for the assistive technologies (`AppKit.NSImage.accessibilityDescription`).
    public var accessibilityDescription: String?
    #endif

    public init(size: NSSize) {
        self.size = size
        #if canImport(AppKit)
        self.nativeImage = AppKit.NSImage(size: AppKit.NSSize(width: size.width, height: size.height))
        #endif
    }

    /// The part of the image that lines up with what is next to it, y up. In a symbol it stands on the baseline.
    public var alignmentRect: NSRect {
        #if canImport(AppKit)
        if let rect = nativeImage?.alignmentRect {
            return NSRect(x: rect.origin.x, y: rect.origin.y, width: rect.width, height: rect.height)
        }
        #endif
        return NSRect(x: 0, y: 0, width: size.width, height: size.height)
    }

    public init?(named name: String, bundleIdentifier: String? = nil) {
        #if canImport(AppKit)
        let found: AppKit.NSImage?
        if let bundleIdentifier, let bundle = Bundle(identifier: bundleIdentifier),
           let resource = bundle.image(forResource: name) {
            found = resource
        } else {
            found = AppKit.NSImage(named: name)
        }
        guard let found else { return nil }
        self.nativeImage = found
        self.size = NSSize(width: Double(found.size.width), height: Double(found.size.height))
        #else
        return nil
        #endif
    }

    /// - Parameter weight: The weight of the symbol, from 100 to 900.
    public init?(systemSymbolName name: String, pointSize: Double, weight: Double = 400, color: NSColor? = nil) {
        #if canImport(AppKit)
        var configuration = AppKit.NSImage.SymbolConfiguration(pointSize: pointSize, weight: Self.nativeWeight(weight))
        if let color {
            let nativeColor = AppKit.NSColor(
                srgbRed: color.redComponent,
                green: color.greenComponent,
                blue: color.blueComponent,
                alpha: color.alphaComponent
            )
            configuration = configuration.applying(.init(paletteColors: [nativeColor]))
        }
        guard let found = AppKit.NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) else { return nil }
        self.nativeImage = found
        self.size = NSSize(width: Double(found.size.width), height: Double(found.size.height))
        #else
        guard let pixels = WindowsSystemSymbols.rasterize(name, size: pointSize, weight: weight, color: color) else { return nil }
        let side = max(1, Int(pointSize.rounded(.up)))
        self.size = NSSize(width: pointSize, height: pointSize)
        self.pixels = pixels
        self.pixelsWide = side
        self.pixelsHigh = side
        self.isTemplate = color == nil
        self.systemSymbolName = name
        self.symbolPointSize = pointSize
        self.symbolWeight = weight
        self.symbolColor = color
        #endif
    }

    #if canImport(AppKit)
    private static func nativeWeight(_ weight: Double) -> AppKit.NSFont.Weight {
        let steps: [(Double, AppKit.NSFont.Weight)] = [
            (100, .ultraLight), (200, .thin), (300, .light), (400, .regular), (500, .medium), (600, .semibold),
            (700, .bold), (800, .heavy), (900, .black),
        ]
        return steps.min { abs($0.0 - weight) < abs($1.0 - weight) }!.1
    }
    #endif

    #if canImport(CoreGraphics)
    public init(cgImage: CoreGraphics.CGImage, size: NSSize) {
        self.size = size
        #if canImport(AppKit)
        self.nativeImage = AppKit.NSImage(
            cgImage: cgImage,
            size: AppKit.NSSize(width: size.width, height: size.height)
        )
        #endif
    }
    #endif
}

// MARK: - NSGraphicsContext

/// An object that represents a graphics context (`AppKit.NSGraphicsContext`).
///
/// On Windows, while a view draws, `current` is the context whose `cgContext` is the one of AtomicGraphics the view
/// draws in, as `drawingContext` gives it: in the coordinates of the view from its top, as the context of a flipped
/// view is on the Mac. What is drawn there, CoreText's lines among it, is what the window shows.
@MainActor @preconcurrency
public final class NSGraphicsContext {
    public let isFlipped: Bool
    #if canImport(CoreGraphics)
    public let cgContext: CoreGraphics.CGContext?
    #else
    /// The context of AtomicGraphics that is drawn in (`AppKit.NSGraphicsContext.cgContext`).
    public let cgContext: AtomicGraphics.CGContext
    #endif
    #if canImport(AppKit)
    private let nativeContext: AppKit.NSGraphicsContext?
    #endif

    private static var stack: [NSGraphicsContext?] = []
    public static var current: NSGraphicsContext? {
        didSet {
            #if canImport(AppKit)
            AppKit.NSGraphicsContext.current = current?.nativeContext
            #endif
        }
    }

    public init(flipped: Bool = false) {
        self.isFlipped = flipped
        #if canImport(CoreGraphics)
        self.cgContext = nil
        #else
        self.cgContext = AtomicGraphics.CGContext(bounds: AtomicGraphics.CGRect(x: 0, y: 0, width: 0, height: 0))
        #endif
        #if canImport(AppKit)
        self.nativeContext = nil
        #endif
    }

    #if canImport(CoreGraphics)
    public init(cgContext: CoreGraphics.CGContext, flipped: Bool) {
        self.isFlipped = flipped
        self.cgContext = cgContext
        #if canImport(AppKit)
        self.nativeContext = AppKit.NSGraphicsContext(cgContext: cgContext, flipped: flipped)
        #endif
    }
    #else
    /// A graphics context over a context of AtomicGraphics (`AppKit.NSGraphicsContext.init(cgContext:flipped:)`).
    public init(cgContext: AtomicGraphics.CGContext, flipped: Bool) {
        self.isFlipped = flipped
        self.cgContext = cgContext
    }
    #endif

    /// Saves the state of the current context, and the current context, until `restoreGraphicsState()`
    /// (`AppKit.NSGraphicsContext.saveGraphicsState()`).
    public static func saveGraphicsState() {
        stack.append(current)
        #if canImport(AppKit)
        AppKit.NSGraphicsContext.saveGraphicsState()
        #elseif !canImport(CoreGraphics)
        current?.cgContext.saveGState()
        #endif
    }

    public static func restoreGraphicsState() {
        #if canImport(AppKit)
        AppKit.NSGraphicsContext.restoreGraphicsState()
        #endif
        if let previous = stack.popLast() {
            current = previous
            #if !canImport(AppKit) && !canImport(CoreGraphics)
            previous?.cgContext.restoreGState()
            #endif
        }
    }

    #if !canImport(CoreGraphics)
    /// Saves the state of this context (`AppKit.NSGraphicsContext.saveGraphicsState()`).
    public func saveGraphicsState() { cgContext.saveGState() }

    /// Brings back the state saved last (`AppKit.NSGraphicsContext.restoreGraphicsState()`).
    public func restoreGraphicsState() { cgContext.restoreGState() }
    #endif
}
