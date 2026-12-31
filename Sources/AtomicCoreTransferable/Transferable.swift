#if !canImport(CoreTransferable)
import Foundation
import AtomicCombine
import AtomicUniformTypeIdentifiers

// MARK: - What is transferred

/// A value that can go to another place, as data or as a file, in the types its representation says
/// (`CoreTransferable.Transferable`).
@preconcurrency public protocol Transferable: Sendable {
    associatedtype Representation: TransferRepresentation
    @TransferRepresentationBuilder<Self> static var transferRepresentation: Representation { get }
}

/// One way for a value to go and come: a type of content and how the value becomes it and comes back from it
/// (`CoreTransferable.TransferRepresentation`).
public protocol TransferRepresentation<Item>: Sendable {
    associatedtype Item: Transferable
    /// What the representation is made of; the ones given by the system are made of no other one.
    associatedtype Body: TransferRepresentation = Never
    @TransferRepresentationBuilder<Item> var body: Body { get }
}

extension TransferRepresentation where Body == Never {
    /// The representations given by the system are made of no other one.
    public var body: Never { return fatalError("\(Self.self) is made of no other representation") }
}

extension Never: TransferRepresentation {
    public typealias Item = Never
}

extension Never: Transferable {
    public static var transferRepresentation: Never { return fatalError("Never is never transferred") }
}

/// Who may see a representation (`CoreTransferable.TransferRepresentationVisibility`).
public struct TransferRepresentationVisibility: Sendable, Equatable {
    /// How far from the app the representation may go: the larger, the fewer see it.
    let reach: Int

    /// Every app.
    public static let all = TransferRepresentationVisibility(reach: 0)
    /// The apps of the same group.
    public static let group = TransferRepresentationVisibility(reach: 1)
    /// Only the app itself.
    public static let ownProcess = TransferRepresentationVisibility(reach: 2)

    /// Whether what has this visibility is seen by `audience`.
    func isSeen(by audience: TransferRepresentationVisibility) -> Bool { reach <= audience.reach }
}

// MARK: - The builder

/// Puts together the representations of a value, the first one being the one preferred
/// (`CoreTransferable.TransferRepresentationBuilder`).
@resultBuilder
public struct TransferRepresentationBuilder<Item: Transferable> {
    public static func buildExpression<Encoder, Decoder>(_ content: CodableRepresentation<Item, Encoder, Decoder>)
    -> CodableRepresentation<Item, Encoder, Decoder>
    where Item: Decodable, Item: Encodable, Encoder: TopLevelEncoder, Encoder: Sendable, Decoder: TopLevelDecoder,
          Decoder: Sendable, Encoder.Output == Data, Decoder.Input == Data {
        content
    }

    public static func buildExpression<R: TransferRepresentation>(_ content: R) -> R where R.Item == Item {
        content
    }

    public static func buildBlock<Content: TransferRepresentation>(_ content: Content) -> Content where Content.Item == Item {
        content
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation>(_ content1: C1, _ content2: C2)
    -> TupleTransferRepresentation<Item, (C1, C2)> where C1.Item == Item, C2.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2)>((content1, content2))
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation>(_ content1: C1, _ content2: C2, _ content3: C3)
    -> TupleTransferRepresentation<Item, (C1, C2, C3)> where C1.Item == Item, C2.Item == Item, C3.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2, C3)>((content1, content2, content3))
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4)
    -> TupleTransferRepresentation<Item, (C1, C2, C3, C4)> where C1.Item == Item, C2.Item == Item, C3.Item == Item, C4.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2, C3, C4)>((content1, content2, content3, content4))
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5)
    -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5)> where C1.Item == Item, C2.Item == Item, C3.Item == Item, C4.Item == Item, C5.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5)>((content1, content2, content3, content4, content5))
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6)
    -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6)> where C1.Item == Item, C2.Item == Item, C3.Item == Item, C4.Item == Item, C5.Item == Item, C6.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6)>((content1, content2, content3, content4, content5, content6))
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C7: TransferRepresentation>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6, _ content7: C7)
    -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7)> where C1.Item == Item, C2.Item == Item, C3.Item == Item, C4.Item == Item, C5.Item == Item, C6.Item == Item, C7.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7)>((content1, content2, content3, content4, content5, content6, content7))
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C7: TransferRepresentation, C8: TransferRepresentation>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6, _ content7: C7, _ content8: C8)
    -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8)> where C1.Item == Item, C2.Item == Item, C3.Item == Item, C4.Item == Item, C5.Item == Item, C6.Item == Item, C7.Item == Item, C8.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8)>((content1, content2, content3, content4, content5, content6, content7, content8))
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C7: TransferRepresentation, C8: TransferRepresentation, C9: TransferRepresentation>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6, _ content7: C7, _ content8: C8, _ content9: C9)
    -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8, C9)> where C1.Item == Item, C2.Item == Item, C3.Item == Item, C4.Item == Item, C5.Item == Item, C6.Item == Item, C7.Item == Item, C8.Item == Item, C9.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8, C9)>((content1, content2, content3, content4, content5, content6, content7, content8, content9))
    }

    public static func buildBlock<C1: TransferRepresentation, C2: TransferRepresentation, C3: TransferRepresentation, C4: TransferRepresentation, C5: TransferRepresentation, C6: TransferRepresentation, C7: TransferRepresentation, C8: TransferRepresentation, C9: TransferRepresentation, C10: TransferRepresentation>(_ content1: C1, _ content2: C2, _ content3: C3, _ content4: C4, _ content5: C5, _ content6: C6, _ content7: C7, _ content8: C8, _ content9: C9, _ content10: C10)
    -> TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8, C9, C10)> where C1.Item == Item, C2.Item == Item, C3.Item == Item, C4.Item == Item, C5.Item == Item, C6.Item == Item, C7.Item == Item, C8.Item == Item, C9.Item == Item, C10.Item == Item {
        TupleTransferRepresentation<Item, (C1, C2, C3, C4, C5, C6, C7, C8, C9, C10)>((content1, content2, content3, content4, content5, content6, content7, content8, content9, content10))
    }
}

/// Several representations of a value, in the order they were written (`CoreTransferable.TupleTransferRepresentation`).
public struct TupleTransferRepresentation<Item: Transferable, Value: Sendable>: TransferRepresentation, _TransferEntries {
    let value: Value

    init(_ value: Value) { self.value = value }

    func _entries() -> [Any] {
        Mirror(reflecting: value).children.flatMap { child -> [Any] in
            guard let part = child.value as? any TransferRepresentation else { return [] }
            return _anyEntries(of: part)
        }
    }
}

// MARK: - The representations

/// A value that goes as data of one type (`CoreTransferable.DataRepresentation`).
public struct DataRepresentation<Item: Transferable>: TransferRepresentation, _TransferEntries {
    let contentType: UTType
    let exporting: (@Sendable (Item) async throws -> Data)?
    let importing: (@Sendable (Data) async throws -> Item)?

    public init(contentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data,
                importing: @escaping @Sendable (Data) async throws -> Item) {
        self.contentType = contentType
        self.exporting = exporting
        self.importing = importing
    }

    public init(exportedContentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data) {
        contentType = exportedContentType
        self.exporting = exporting
        importing = nil
    }

    public init(importedContentType: UTType, importing: @escaping @Sendable (Data) async throws -> Item) {
        contentType = importedContentType
        exporting = nil
        self.importing = importing
    }

    func _entries() -> [Any] {
        var entry = _TransferEntry<Item>(contentType: contentType)
        if let exporting { entry.exporting = { .data(try await exporting($0)) } }
        if let importing {
            entry.importing = { content in
                // As on the Mac, what is only data is not taken from a file.
                guard case let .data(data) = content else { throw TransferableError.importFailed }
                return try await importing(data)
            }
        }
        return [entry]
    }
}

/// A file that is sent (`CoreTransferable.SentTransferredFile`).
public struct SentTransferredFile: Sendable {
    public let file: URL
    public let allowAccessingOriginalFile: Bool

    public init(_ file: URL, allowAccessingOriginalFile: Bool = false) {
        self.file = file
        self.allowAccessingOriginalFile = allowAccessingOriginalFile
    }
}

/// A file that is received (`CoreTransferable.ReceivedTransferredFile`).
public struct ReceivedTransferredFile: Sendable {
    public let file: URL
    /// Whether `file` is the one that was sent, and not a copy of it.
    public let isOriginalFile: Bool

    init(file: URL, isOriginalFile: Bool) {
        self.file = file
        self.isOriginalFile = isOriginalFile
    }
}

/// A value that goes as a file of one type (`CoreTransferable.FileRepresentation`).
public struct FileRepresentation<Item: Transferable>: TransferRepresentation, _TransferEntries {
    let contentType: UTType
    let exporting: (@Sendable (Item) async throws -> SentTransferredFile)?
    let importing: (@Sendable (ReceivedTransferredFile) async throws -> Item)?

    public init(contentType: UTType, shouldAttemptToOpenInPlace: Bool = false,
                exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile,
                importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
        self.contentType = contentType
        self.exporting = exporting
        self.importing = importing
    }

    public init(exportedContentType: UTType, shouldAllowToOpenInPlace: Bool = false,
                exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile) {
        contentType = exportedContentType
        self.exporting = exporting
        importing = nil
    }

    public init(importedContentType: UTType, shouldAttemptToOpenInPlace: Bool = false,
                importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item) {
        contentType = importedContentType
        exporting = nil
        self.importing = importing
    }

    func _entries() -> [Any] {
        var entry = _TransferEntry<Item>(contentType: contentType)
        entry.exportsFile = exporting != nil
        entry.importsFile = importing != nil
        if let exporting {
            entry.exporting = { item in
                let sent = try await exporting(item)
                return .file(sent.file, isOriginal: sent.allowAccessingOriginalFile)
            }
        }
        if let importing {
            let type = contentType
            entry.importing = { content in
                switch content {
                case let .file(url, isOriginal):
                    return try await importing(ReceivedTransferredFile(file: url, isOriginalFile: isOriginal))
                case let .data(data):
                    // Data that comes for a file is written to a file of its own first.
                    let url = try _TransferFiles.newFile(named: UUID().uuidString, type: type)
                    try data.write(to: url)
                    return try await importing(ReceivedTransferredFile(file: url, isOriginalFile: false))
                }
            }
        }
        return [entry]
    }
}

/// A value that goes as JSON or another coding of it (`CoreTransferable.CodableRepresentation`).
@preconcurrency public struct CodableRepresentation<Item, Encoder, Decoder>: TransferRepresentation, Sendable, _TransferEntries
where Item: Transferable, Item: Decodable, Item: Encodable, Encoder: TopLevelEncoder, Encoder: Sendable,
      Decoder: TopLevelDecoder, Decoder: Sendable, Encoder.Output == Data, Decoder.Input == Data {
    let contentType: UTType
    let encoder: Encoder
    let decoder: Decoder

    public init(for itemType: Item.Type = Item.self, contentType: UTType)
    where Encoder == JSONEncoder, Decoder == JSONDecoder {
        self.init(for: itemType, contentType: contentType, encoder: JSONEncoder(), decoder: JSONDecoder())
    }

    public init(for itemType: Item.Type = Item.self, contentType: UTType, encoder: Encoder, decoder: Decoder) {
        self.contentType = contentType
        self.encoder = encoder
        self.decoder = decoder
    }

    func _entries() -> [Any] {
        let encoder = encoder, decoder = decoder
        return DataRepresentation<Item>(
            contentType: contentType,
            exporting: { try encoder.encode($0) },
            importing: { try decoder.decode(Item.self, from: $0) }
        )._entries()
    }
}

/// A value that goes as another value that can be transferred (`CoreTransferable.ProxyRepresentation`).
public struct ProxyRepresentation<Item, ProxyRepresentation>: TransferRepresentation, _TransferEntries
where Item: Transferable, ProxyRepresentation: Transferable {
    /// The exporter when it does not wait, so that conditions and names can be asked of the proxy at once.
    let exportingAtOnce: (@Sendable (Item) throws -> ProxyRepresentation)?
    let exporting: (@Sendable (Item) async throws -> ProxyRepresentation)?
    let importing: (@Sendable (ProxyRepresentation) async throws -> Item)?

    public init(importing: @escaping @Sendable (ProxyRepresentation) throws -> Item) {
        exportingAtOnce = nil
        exporting = nil
        self.importing = { try importing($0) }
    }

    public init(importing: @escaping @Sendable (ProxyRepresentation) async throws -> Item) {
        exportingAtOnce = nil
        exporting = nil
        self.importing = importing
    }

    public init(exporting: @escaping @Sendable (Item) throws -> ProxyRepresentation) {
        exportingAtOnce = exporting
        self.exporting = { try exporting($0) }
        importing = nil
    }

    @available(*, deprecated, message: "A synchronous exporter should be used instead.")
    public init(exporting: @escaping @Sendable (Item) async throws -> ProxyRepresentation) {
        exportingAtOnce = nil
        self.exporting = exporting
        importing = nil
    }

    public init(exporting: @escaping @Sendable (Item) throws -> ProxyRepresentation,
                importing: @escaping @Sendable (ProxyRepresentation) throws -> Item) {
        exportingAtOnce = exporting
        self.exporting = { try exporting($0) }
        self.importing = { try importing($0) }
    }

    @available(*, deprecated, message: "A synchronous exporter should be used instead.")
    public init(exporting: @escaping @Sendable (Item) async throws -> ProxyRepresentation,
                importing: @escaping @Sendable (ProxyRepresentation) async throws -> Item) {
        exportingAtOnce = nil
        self.exporting = exporting
        self.importing = importing
    }

    public init(exporting: @escaping @Sendable (Item) throws -> ProxyRepresentation,
                importing: @escaping @Sendable (ProxyRepresentation) async throws -> Item) {
        exportingAtOnce = exporting
        self.exporting = { try exporting($0) }
        self.importing = importing
    }

    func _entries() -> [Any] {
        let exportingAtOnce = exportingAtOnce, exporting = exporting, importing = importing
        return _transferEntries(of: ProxyRepresentation.self).map { proxied -> Any in
            var entry = _TransferEntry<Item>(contentType: proxied.contentType)
            entry.visibility = proxied.visibility
            entry.exportsFile = proxied.exportsFile
            entry.importsFile = proxied.importsFile
            if let exporting, let export = proxied.exporting {
                entry.exporting = { item in try await export(try await exporting(item)) }
                if let condition = proxied.condition {
                    entry.condition = { item in
                        guard let exportingAtOnce, let proxy = try? exportingAtOnce(item) else { return true }
                        return condition(proxy)
                    }
                }
                if let name = proxied.suggestedName {
                    entry.suggestedName = { item in (try? exportingAtOnce?(item)).flatMap(name) }
                }
            }
            // As on the Mac, the types the proxy takes are said even when this representation does not take them back.
            if let take = proxied.importing {
                entry.importing = { content in
                    guard let importing else { throw TransferableError.importFailed }
                    return try await importing(try await take(content))
                }
            }
            return entry
        }
    }
}

// MARK: - Changing a representation

extension TransferRepresentation {
    /// Shows the representation only to `visibility` (`CoreTransferable.TransferRepresentation.visibility(_:)`).
    public func visibility(_ visibility: TransferRepresentationVisibility) -> some TransferRepresentation<Item> {
        _ChangedRepresentation(base: self) { $0.visibility = visibility }
    }

    /// Exports the value this way only when `condition` holds for it
    /// (`CoreTransferable.TransferRepresentation.exportingCondition(_:)`).
    public func exportingCondition(_ condition: @escaping @Sendable (Item) -> Bool) -> _ConditionalTransferRepresentation<Self> {
        _ConditionalTransferRepresentation(base: self, condition: condition)
    }

    /// The name of the file the value goes in (`CoreTransferable.TransferRepresentation.suggestedFileName(_:)`).
    public func suggestedFileName(_ fileName: String) -> some TransferRepresentation<Item> {
        _ChangedRepresentation(base: self) { $0.suggestedName = { _ in fileName } }
    }

    /// The name of the file each value goes in (`CoreTransferable.TransferRepresentation.suggestedFileName(_:)`).
    public func suggestedFileName(_ fileName: @escaping @Sendable (Item) -> String?) -> some TransferRepresentation<Item> {
        _ChangedRepresentation(base: self) { $0.suggestedName = fileName }
    }
}

/// A representation that exports only the values a condition holds for.
public struct _ConditionalTransferRepresentation<Base: TransferRepresentation>: TransferRepresentation, _TransferEntries {
    public typealias Item = Base.Item

    let base: Base
    let condition: @Sendable (Base.Item) -> Bool

    func _entries() -> [Any] {
        let condition = condition
        return _transferEntries(of: base).map { entry -> Any in
            var entry = entry
            let before = entry.condition
            entry.condition = { item in (before?(item) ?? true) && condition(item) }
            return entry
        }
    }
}

/// A representation with something of it changed: who sees it, or the name of its file.
struct _ChangedRepresentation<Base: TransferRepresentation>: TransferRepresentation, _TransferEntries {
    typealias Item = Base.Item

    let base: Base
    let change: @Sendable (inout _TransferEntry<Base.Item>) -> Void

    func _entries() -> [Any] {
        _transferEntries(of: base).map { entry -> Any in
            var entry = entry
            change(&entry)
            return entry
        }
    }
}

// MARK: - The values of Foundation

extension String: Transferable {
    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: .utf8PlainText) { Data($0.utf8) } importing: { data in
            guard let string = String(data: data, encoding: .utf8) else { throw TransferableError.importFailed }
            return string
        }
    }
}

extension Data: Transferable {
    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: .data) { $0 } importing: { $0 }
    }
}

extension URL: Transferable {
    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: .url) { Data($0.absoluteString.utf8) } importing: { try URL._transferred($0) }
        DataRepresentation(contentType: .fileURL) { Data($0.absoluteString.utf8) } importing: { try URL._transferred($0) }
            .exportingCondition { $0.isFileURL }
    }

    fileprivate static func _transferred(_ data: Data) throws -> URL {
        guard let text = String(data: data, encoding: .utf8), let url = URL(string: text) else {
            throw TransferableError.importFailed
        }
        return url
    }
}

extension AttributedString: Transferable {
    /// Only as plain text: Windows has no RTF to give the attributes in.
    public static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(contentType: .utf8PlainText) { Data(String($0.characters).utf8) } importing: { data in
            guard let string = String(data: data, encoding: .utf8) else { throw TransferableError.importFailed }
            return AttributedString(string)
        }
    }
}

// MARK: - Exporting and importing

extension Transferable {
    /// The types the values of this type go in (`CoreTransferable.Transferable.exportedContentTypes(visibility:)`).
    public static func exportedContentTypes(visibility: TransferRepresentationVisibility = .all) -> [UTType] {
        _uniqued(_transferEntries(of: Self.self).filter { $0.exporting != nil && $0.visibility.isSeen(by: visibility) }
            .map(\.contentType))
    }

    /// The types the values of this type come from (`CoreTransferable.Transferable.importedContentTypes()`).
    public static func importedContentTypes() -> [UTType] {
        _uniqued(_transferEntries(of: Self.self).filter { $0.importing != nil }.map(\.contentType))
    }

    /// The types this value goes in (`CoreTransferable.Transferable.exportedContentTypes(_:)`).
    public func exportedContentTypes(_ visibility: TransferRepresentationVisibility = .all) -> [UTType] {
        _uniqued(_transferEntries(of: Self.self)
            .filter { $0.exporting != nil && $0.visibility.isSeen(by: visibility) && $0.allows(self) }
            .map(\.contentType))
    }

    /// The types this value comes from (`CoreTransferable.Transferable.importedContentTypes()`).
    public func importedContentTypes() -> [UTType] { Self.importedContentTypes() }

    /// The name the file of this value is given (`CoreTransferable.Transferable.suggestedFilename`).
    public var suggestedFilename: String? {
        for entry in _transferEntries(of: Self.self) where entry.exporting != nil && entry.allows(self) {
            if let name = entry.suggestedName?(self) { return name }
        }
        return nil
    }

    /// This value as data of `contentType`, or of the type it prefers (`CoreTransferable.Transferable.exported(as:)`).
    public func exported(as contentType: UTType?) async throws -> Data {
        // The Mac says the import failed when a value has not the type asked for.
        guard let entry = exportingEntry(contentType), let export = entry.exporting else {
            throw TransferableError.importFailed
        }
        switch try await export(self) {
        case let .data(data): return data
        case let .file(url, _): return try Data(contentsOf: url)
        }
    }

    /// Writes this value in a new file in `destinationDirectory` (`CoreTransferable.Transferable.export(to:contentType:)`).
    public func export(to destinationDirectory: URL, contentType: UTType?) async throws -> URL {
        guard let entry = exportingEntry(contentType), let export = entry.exporting else {
            throw TransferableError.exportFailed
        }
        switch try await export(self) {
        case let .data(data):
            let name = UUID().uuidString + _TransferFiles.dottedExtension(of: entry.contentType)
            let url = destinationDirectory.appendingPathComponent(name)
            try data.write(to: url)
            return url
        case let .file(source, _):
            // The file keeps its name, unless one there has it already.
            var url = destinationDirectory.appendingPathComponent(source.lastPathComponent)
            if FileManager.default.fileExists(atPath: url.path) {
                let pathExtension = source.pathExtension
                let stem = source.deletingPathExtension().lastPathComponent
                url = destinationDirectory.appendingPathComponent(
                    stem + "-" + UUID().uuidString + (pathExtension.isEmpty ? "" : "." + pathExtension))
            }
            try FileManager.default.copyItem(at: source, to: url)
            return url
        }
    }

    /// Gives `fileHandler` a file with this value, which is gone after it
    /// (`CoreTransferable.Transferable.withExportedFile(contentType:fileHandler:)`).
    public func withExportedFile<Result>(
        contentType: UTType?, fileHandler: (URL) async throws -> Result
    ) async throws -> Result {
        let folder = try _TransferFiles.newFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        return try await fileHandler(try await export(to: folder, contentType: contentType))
    }

    /// The value in `data` of `contentType`, or of the first type it comes from
    /// (`CoreTransferable.Transferable.init(importing:contentType:)`).
    public init(importing data: Data, contentType: UTType?) async throws {
        guard let take = Self.importingEntries(contentType).first?.importing else { throw TransferableError.importFailed }
        self = try await take(.data(data))
    }

    /// The value in the file at `file` (`CoreTransferable.Transferable.init(importing:contentType:)`).
    public init(importing file: URL, contentType: UTType?) async throws {
        guard let take = Self.importingEntries(contentType).first?.importing else { throw TransferableError.importFailed }
        self = try await take(.file(file, isOriginal: true))
    }

    private func exportingEntry(_ contentType: UTType?) -> _TransferEntry<Self>? {
        // Only the type itself, as on the Mac: a String is not given for `.plainText`, which its `.utf8PlainText`
        // conforms to.
        _transferEntries(of: Self.self).first { entry in
            entry.exporting != nil && entry.allows(self) && (contentType.map { $0 == entry.contentType } ?? true)
        }
    }

    private static func importingEntries(_ contentType: UTType?) -> [_TransferEntry<Self>] {
        _transferEntries(of: Self.self).filter { entry in
            entry.importing != nil && (contentType.map { $0 == entry.contentType } ?? true)
        }
    }
}

// MARK: - Inside

/// Why a value was not transferred; the Mac gives the same name.
enum TransferableError: Error {
    case importFailed
    case exportFailed
}

/// What goes or comes: data, or a file.
enum _TransferContent: Sendable {
    case data(Data)
    case file(URL, isOriginal: Bool)
}

/// One type a value goes in or comes from, with all the representations around it already applied.
struct _TransferEntry<Item: Transferable>: Sendable {
    var contentType: UTType
    var visibility = TransferRepresentationVisibility.all
    var exporting: (@Sendable (Item) async throws -> _TransferContent)?
    var importing: (@Sendable (_TransferContent) async throws -> Item)?
    var condition: (@Sendable (Item) -> Bool)?
    var suggestedName: (@Sendable (Item) -> String?)?
    /// Whether what is exported is a file, and whether what is imported is taken from one.
    var exportsFile = false
    var importsFile = false

    init(contentType: UTType) { self.contentType = contentType }

    func allows(_ item: Item) -> Bool { condition?(item) ?? true }
}

/// A representation that says its entries itself, instead of through its `body`.
protocol _TransferEntries {
    /// The `_TransferEntry<Item>` of the representation.
    func _entries() -> [Any]
}

/// The entries of `representation`, in order.
func _transferEntries<R: TransferRepresentation>(of representation: R) -> [_TransferEntry<R.Item>] {
    if let made = representation as? any _TransferEntries {
        return made._entries().compactMap { $0 as? _TransferEntry<R.Item> }
    }
    if R.Body.self == Never.self { return [] }
    return _transferEntries(of: representation.body).compactMap { $0 as Any as? _TransferEntry<R.Item> }
}

/// The entries of the values of `type`.
func _transferEntries<T: Transferable>(of type: T.Type) -> [_TransferEntry<T>] {
    _transferEntries(of: T.transferRepresentation).compactMap { $0 as Any as? _TransferEntry<T> }
}

private func _anyEntries<R: TransferRepresentation>(of representation: R) -> [Any] {
    _transferEntries(of: representation).map { $0 }
}

private func _uniqued(_ types: [UTType]) -> [UTType] {
    var seen = Set<UTType>()
    return types.filter { seen.insert($0).inserted }
}

/// The files made for what is transferred.
enum _TransferFiles {
    static func newFolder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Transferred-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func newFile(named name: String, type: UTType) throws -> URL {
        try newFolder().appendingPathComponent(name + dottedExtension(of: type))
    }

    /// The extension of the files of `type`, or of the type it is a kind of when it has none: `.txt` for
    /// `.utf8PlainText`, as on the Mac.
    static func dottedExtension(of type: UTType) -> String {
        let found = type.preferredFilenameExtension
            ?? type.supertypes.sorted { $0.identifier < $1.identifier }.lazy.compactMap(\.preferredFilenameExtension).first
        return found.map { "." + $0 } ?? ""
    }
}
#endif
