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

    /// Decodes pasteboard contents into instances of the requested classes (`NSURL`, `NSString`).
    public func readObjects(forClasses classArray: [AnyClass], options: [NSPasteboard.ReadingOptionKey: Any]? = nil) -> [Any]? {
        let wantsURL = classArray.contains { $0 == NSURL.self }
        let wantsString = classArray.contains { $0 == NSString.self }
        var results: [Any] = []
        if let items = pasteboardItems, !items.isEmpty {
            for item in items {
                if wantsURL, let raw = item.string(forType: .fileURL), let url = NSURL(string: raw) {
                    results.append(url)
                } else if wantsString, let text = item.string(forType: .string) {
                    results.append(NSString(string: text))
                }
            }
        }
        if results.isEmpty {
            if wantsURL, let raw = string(forType: .fileURL), let url = NSURL(string: raw) {
                results.append(url)
            } else if wantsString, let text = string(forType: .string) {
                results.append(NSString(string: text))
            }
        }
        return results.isEmpty ? nil : results
    }
}
#endif
