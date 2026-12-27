#if !canImport(AppKit)
import Foundation

extension NSPasteboard {
    /// A key used to specify options when decoding pasteboard objects.
    public struct ReadingOptionKey: RawRepresentable, Hashable, Sendable {
        /// The key name passed to the reader.
        public let rawValue: String

        /// Creates an option key from its name.
        public init(rawValue: String) {
            self.rawValue = rawValue
        }
    }

    /// Decodes pasteboard contents into instances of the requested classes.
    ///
    /// - Note: Pending in AtomicKit: Returns nil pending object decoding.
    public func readObjects(forClasses classArray: [AnyClass], options: [NSPasteboard.ReadingOptionKey: Any]? = nil) -> [Any]? {
        AtomicKitPending.note("NSPasteboard.readObjects(forClasses:options:)")
        return nil
    }
}
#endif
