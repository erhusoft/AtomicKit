#if !canImport(AppKit)
import Foundation
import AtomicGraphics

extension NSImage {
    /// The relative size of an image symbol.
    public enum SymbolScale: Int, Sendable {
        /// Uses a small symbol.
        case small = 1
        /// Uses a medium symbol.
        case medium = 2
        /// Uses a large symbol.
        case large = 3
    }

    /// Settings for displaying a symbol image.
    ///
    public class SymbolConfiguration: NSObject {
        let pointSize: AtomicGraphics.CGFloat
        let weight: NSFont.Weight
        let scale: NSImage.SymbolScale

        /// Creates a symbol configuration from a size, weight and scale.
        ///
        public init(pointSize: AtomicGraphics.CGFloat, weight: NSFont.Weight, scale: NSImage.SymbolScale) {
            self.pointSize = pointSize
            self.weight = weight
            self.scale = scale
        }
    }

    /// Returns the symbol with the requested size and scale.
    public func withSymbolConfiguration(_ configuration: SymbolConfiguration) -> NSImage? {
        guard let name = systemSymbolName else { return nil }
        let scale: Double = switch configuration.scale {
        case .small: 0.78
        case .medium: 1
        case .large: 1.28
        }
        let weights: [NSFont.Weight: Double] = [
            .ultraLight: 100, .thin: 200, .light: 300, .regular: 400, .medium: 500,
            .semibold: 600, .bold: 700, .heavy: 800, .black: 900
        ]
        let image = NSImage(systemSymbolName: name, pointSize: configuration.pointSize * scale,
                            weight: weights[configuration.weight] ?? 400)
        image?.accessibilityDescription = accessibilityDescription
        return image
    }

    /// Creates an image from the symbol catalog.
    ///
    /// Windows resolves supported names to the installed system icon font.
    public convenience init?(systemSymbolName name: String, accessibilityDescription description: String?) {
        self.init(systemSymbolName: name, pointSize: 16)
        self.accessibilityDescription = description
    }
}
#endif
