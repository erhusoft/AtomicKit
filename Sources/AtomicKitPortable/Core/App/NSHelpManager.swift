import Foundation

/// The help of the app (`AppKit.NSHelpManager`). Windows has no viewer of help books: opening an anchor does nothing
/// there, so that the code of AppKit that asks for one runs as it is.
@MainActor public final class NSHelpManager {
    /// The name of a place in a help book (`AppKit.NSHelpManager.AnchorName`).
    public typealias AnchorName = String
    /// The name of a help book (`AppKit.NSHelpManager.BookName`).
    public typealias BookName = String

    /// The help of the app.
    public static let shared = NSHelpManager()

    private init() {}

    /// Opens the help book at `anchor` (`AppKit.NSHelpManager.openHelpAnchor(_:inBook:)`).
    public func openHelpAnchor(_ anchor: AnchorName, inBook book: BookName?) {}
}
