#if !canImport(AppKit)
import Foundation

/// A value that can be represented on a pasteboard.
///
/// - Note: Pending in AtomicKit: Defines the writing contract. Pasteboard drag writers are not consumed yet.
public protocol NSPasteboardWriting: NSObjectProtocol {}

/// Gives file drag delegates a pasteboard writer for an NSURL.
///
/// - Note: Pending in AtomicKit: Provides the protocol conformance for file drags.
extension NSURL: NSPasteboardWriting {}
#endif
