#if !canImport(AppKit)
/// The name of an action or callback on platforms without Objective-C selectors.
///
/// On Windows, use `Selector("save:")` in application code and register a handler
/// with ``NSApplication/registerAction(_:on:handler:)``. The Swift compiler
/// requires Objective-C interoperability to compile `#selector`. For buttons
/// whose action stays local, prefer the closure in ``NSControl/onAction``.
public struct Selector: RawRepresentable, Hashable, Sendable {
    /// The selector name, including any argument separators.
    public let rawValue: String

    /// Creates a selector from its name.
    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates a selector from its name.
    public init(_ name: String) {
        self.init(rawValue: name)
    }
}
#endif
