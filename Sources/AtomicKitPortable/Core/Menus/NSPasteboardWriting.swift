#if !canImport(AppKit)
import Foundation

/// A value that can be put on a pasteboard (`AppKit.NSPasteboardWriting`).
public protocol NSPasteboardWriting: NSObjectProtocol {
    /// The types it can be put as.
    func writableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType]
    /// What it is as `type`: data, or text.
    func pasteboardPropertyList(forType type: NSPasteboard.PasteboardType) -> Any?
}

/// An address goes as a file or as an address (`AppKit.NSURL` as `NSPasteboardWriting`).
extension NSURL: NSPasteboardWriting {
    public func writableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType] {
        isFileURL ? [.fileURL] : [.URL]
    }

    public func pasteboardPropertyList(forType type: NSPasteboard.PasteboardType) -> Any? {
        type == .fileURL || type == .URL ? absoluteString : nil
    }
}

/// Text goes as text (`AppKit.NSString` as `NSPasteboardWriting`).
extension NSString: NSPasteboardWriting {
    public func writableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType] { [.string] }

    public func pasteboardPropertyList(forType type: NSPasteboard.PasteboardType) -> Any? {
        type == .string ? String(self) : nil
    }
}
#endif
