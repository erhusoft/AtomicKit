#if !canImport(AppKit)
import Foundation

extension NSLayoutConstraint {
    /// A priority that determines which constraints take precedence.
    public struct Priority: RawRepresentable, Hashable, Sendable {
        /// The numeric priority.
        public let rawValue: Float

        /// Creates a priority from its numeric value.
        public init(rawValue: Float) {
            self.rawValue = rawValue
        }

        /// The standard priority for a constraint that can yield.
        public static let defaultLow = Self(rawValue: 250)
    }
}
#endif
