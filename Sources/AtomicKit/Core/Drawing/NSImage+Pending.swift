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
    /// - Note: Pending in AtomicKit: Stores point size, weight and scale.
    public class SymbolConfiguration: NSObject {
        private let pointSize: AtomicGraphics.CGFloat
        private let weight: NSFont.Weight
        private let scale: NSImage.SymbolScale

        /// Creates a symbol configuration from a size, weight and scale.
        ///
        /// - Note: Pending in AtomicKit: Stores the settings. Symbol rendering is pending.
        public init(pointSize: AtomicGraphics.CGFloat, weight: NSFont.Weight, scale: NSImage.SymbolScale) {
            AtomicKitPending.note("NSImage.SymbolConfiguration.init(pointSize:weight:scale:)")
            self.pointSize = pointSize
            self.weight = weight
            self.scale = scale
        }
    }

    /// Creates an image from the symbol catalog.
    ///
    /// - Note: Pending in AtomicKit: Returns nil. The AppKit symbol catalog does not exist on Windows.
    public convenience init?(systemSymbolName name: String, accessibilityDescription description: String?) {
        AtomicKitPending.note("NSImage.init(systemSymbolName:accessibilityDescription:)")
        return nil
    }
}
#endif
