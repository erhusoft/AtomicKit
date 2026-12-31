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
public final class NSPasteboardItem: NSObject, @unchecked Sendable {
    /// What it has, in the order the types were given.
    package private(set) var orderedData: [(type: NSPasteboard.PasteboardType, data: Data)] = []

    public override init() {
        super.init()
    }

    public init(dataByType: [NSPasteboard.PasteboardType: Data]) {
        orderedData = dataByType.sorted { $0.key.rawValue < $1.key.rawValue }.map { (type: $0.key, data: $0.value) }
        super.init()
    }

    package init(orderedData: [(type: NSPasteboard.PasteboardType, data: Data)]) {
        self.orderedData = orderedData
        super.init()
    }

    public var types: [NSPasteboard.PasteboardType] {
        orderedData.map(\.type)
    }

    public func data(forType type: NSPasteboard.PasteboardType) -> Data? {
        orderedData.first { $0.type == type }?.data
    }

    /// Decodes the stored bytes for the specified type as UTF-8 text.
    public func string(forType type: NSPasteboard.PasteboardType) -> String? {
        guard let data = data(forType: type) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    public func setData(_ data: Data, forType type: NSPasteboard.PasteboardType) -> Bool {
        if let index = orderedData.firstIndex(where: { $0.type == type }) {
            orderedData[index].data = data
        } else {
            orderedData.append((type: type, data: data))
        }
        return true
    }

    /// Puts `string` as `type` (`AppKit.NSPasteboardItem.setString(_:forType:)`).
    @discardableResult
    public func setString(_ string: String, forType type: NSPasteboard.PasteboardType) -> Bool {
        setData(Data(string.utf8), forType: type)
    }

    /// The bytes of what a writer gives: data as it is, text in UTF-8.
    static func data(of propertyList: Any?) -> Data? {
        switch propertyList {
        case let data as Data: data
        case let string as String: Data(string.utf8)
        case let string as NSString: Data(String(string).utf8)
        default: nil
        }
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

    #if !canImport(AppKit)
    /// The source of the drag, when it began in this app (`AppKit.NSDraggingInfo.draggingSource`).
    var draggingSource: Any? { get }
    #endif
}

extension NSDraggingInfo {
    /// The default mask for sessions without explicit source operation information.
    public var draggingSourceOperationMask: NSDragOperation { [.copy, .generic] }
}

#if !canImport(AppKit)
extension NSDraggingInfo {
    /// The source of the drag, when it began in this app (`AppKit.NSDraggingInfo.draggingSource`).
    public var draggingSource: Any? { nil }
}

extension NSPasteboardItem: NSPasteboardWriting {
    public func writableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType] { types }
    public func pasteboardPropertyList(forType type: NSPasteboard.PasteboardType) -> Any? { data(forType: type) }
}

/// Where a drag goes (`AppKit.NSDraggingContext`).
public enum NSDraggingContext: Int, Sendable {
    case outsideApplication = 0
    case withinApplication = 1
}

/// The one a drag comes from (`AppKit.NSDraggingSource`).
@MainActor @preconcurrency
public protocol NSDraggingSource: AnyObject {
    /// What may be done with what is dragged, in or out of the app.
    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation
    /// The drag ended at `screenPoint`, with what was done with it.
    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation)
}

extension NSDraggingSource {
    public func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {}
}

/// Something that is dragged, with where it is drawn (`AppKit.NSDraggingItem`).
@MainActor @preconcurrency
open class NSDraggingItem {
    /// What goes on the pasteboard of the drag.
    public let item: Any
    /// Where it is, in the view the drag begins in.
    open var draggingFrame: NSRect = NSRect(x: 0, y: 0, width: 0, height: 0)

    public init(pasteboardWriter: any NSPasteboardWriting) {
        item = pasteboardWriter
    }
}

/// A drag that began in this app (`AppKit.NSDraggingSession`).
@MainActor @preconcurrency
open class NSDraggingSession {
    private static var lastNumber = 0

    /// The number of the drag, which the views it goes over see as well.
    public let draggingSequenceNumber: Int
    /// What is dragged.
    public let draggingPasteboard: NSPasteboard
    /// Where the pointer is, on the screen.
    open var draggingLocation: NSPoint = NSPoint(x: 0, y: 0)
    /// The items of the drag.
    package let items: [NSDraggingItem]
    /// The one the drag comes from: kept until the drag ends, as AppKit keeps it.
    package let source: any NSDraggingSource

    package init(items: [NSDraggingItem], source: any NSDraggingSource) {
        Self.lastNumber += 1
        draggingSequenceNumber = Self.lastNumber
        self.items = items
        self.source = source
        draggingPasteboard = NSPasteboard()
        draggingPasteboard.writeItems(items.compactMap { $0.item as? NSPasteboardItem })
    }

    /// The text of what is dragged, for the apps that only read text: that of each item, one a line.
    package var text: String? {
        let lines = items.compactMap { ($0.item as? NSPasteboardItem)?.string(forType: .string) }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }
}

extension NSView {
    /// Begins a drag of `items` from this view (`AppKit.NSView.beginDraggingSession(with:event:source:)`). As in AppKit,
    /// the drag runs once this call returns.
    @discardableResult
    public func beginDraggingSession(with items: [NSDraggingItem], event: NSEvent,
                                     source: any NSDraggingSource) -> NSDraggingSession {
        let session = NSDraggingSession(items: items, source: source)
        #if os(Windows)
        if let window { NSWindow.platform?.beginDraggingSession(session, in: window) }
        #endif
        return session
    }
}
#endif
