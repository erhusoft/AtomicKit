import Foundation
import AtomicGraphics

// MARK: - NSDragOperation & NSDraggingInfo

/// Constants that define the types of drag operations (`AppKit.NSDragOperation`).
public struct NSDragOperation: OptionSet, Sendable, Equatable, Hashable {
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    public static let copy = NSDragOperation(rawValue: 1 << 0)
    public static let link = NSDragOperation(rawValue: 1 << 1)
    public static let generic = NSDragOperation(rawValue: 1 << 2)
    public static let `private` = NSDragOperation(rawValue: 1 << 3)
    public static let move = NSDragOperation(rawValue: 1 << 4)
    public static let delete = NSDragOperation(rawValue: 1 << 5)
    public static let every = NSDragOperation(rawValue: UInt.max)
}

/// A single item carried by a pasteboard (`AppKit.NSPasteboardItem`).
public final class NSPasteboardItem: @unchecked Sendable {
    private var storage: [NSPasteboard.PasteboardType: Data] = [:]

    public init(dataByType: [NSPasteboard.PasteboardType: Data] = [:]) {
        self.storage = dataByType
    }

    public var types: [NSPasteboard.PasteboardType] {
        Array(storage.keys)
    }

    public func data(forType type: NSPasteboard.PasteboardType) -> Data? {
        storage[type]
    }

    /// Decodes the stored bytes for the specified type as UTF-8 text.
    public func string(forType type: NSPasteboard.PasteboardType) -> String? {
        guard let data = data(forType: type) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    public func setData(_ data: Data, forType type: NSPasteboard.PasteboardType) -> Bool {
        storage[type] = data
        return true
    }
}

/// Information about a dragging session (`AppKit.NSDraggingInfo`).
@MainActor @preconcurrency
public protocol NSDraggingInfo: AnyObject {
    var draggingSequenceNumber: Int { get }
    var draggingLocation: NSPoint { get }
    var draggingPasteboard: NSPasteboard { get }

    /// The drag operations offered by the source of the current drag.
    ///
    /// - Note: Pending in AtomicKit: The default advertises an empty mask.
    var draggingSourceOperationMask: NSDragOperation { get }
}

extension NSDraggingInfo {
    /// The default mask for sessions without source operation information.
    ///
    /// - Note: Pending in AtomicKit: Returns an empty mask.
    public var draggingSourceOperationMask: NSDragOperation {
        AtomicKitPending.note("NSDraggingInfo.draggingSourceOperationMask")
        return []
    }
}
