#if !canImport(CoreTransferable)
import Foundation
import AtomicUniformTypeIdentifiers

/// Who may see a representation of an item provider (`Foundation.NSItemProviderRepresentationVisibility`).
public enum NSItemProviderRepresentationVisibility: Int, Sendable {
    case all = 0
    case group = 2
    case ownProcess = 3
}

/// How a file of an item provider is given (`Foundation.NSItemProviderFileOptions`).
public struct NSItemProviderFileOptions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    /// The file itself, and not a copy of it.
    public static let openInPlace = NSItemProviderFileOptions(rawValue: 1)
}

/// What a drag, the clipboard or a share carries: the types it has, and the data or the file of each one, given when
/// it is asked for (`Foundation.NSItemProvider`). It is the one of Foundation on the Mac; the Foundation of Windows has
/// none.
open class NSItemProvider: NSObject {
    /// The domain of the errors of item providers (`Foundation.NSItemProvider.errorDomain`).
    public static let errorDomain = "NSItemProviderErrorDomain"

    /// The errors of item providers (`Foundation.NSItemProvider.ErrorCode`).
    public enum ErrorCode: Int, Sendable {
        case unknownError = -1
        case itemUnavailableError = -1000
        case unexpectedValueClassError = -1100
        case unavailableCoercionError = -1200
    }

    /// One type the provider has, and how its content is given.
    struct Representation: Sendable {
        var type: String
        var visibility: NSItemProviderRepresentationVisibility
        var load: Load

        enum Load {
            case data(@Sendable (@escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?)
            case file(NSItemProviderFileOptions, @Sendable (@escaping @Sendable (URL?, Bool, (any Error)?) -> Void) -> Progress?)
        }

        var isFile: Bool {
            if case .file = load { return true }
            return false
        }

        var opensInPlace: Bool {
            if case let .file(options, _) = load { return options.contains(.openInPlace) }
            return false
        }
    }

    private let lock = NSLock()
    private var representations: [Representation] = []
    private var name: String?

    public override init() {
        super.init()
    }

    /// The file at `fileURL`, as a file of its type and as its address (`Foundation.NSItemProvider.init(contentsOf:)`).
    public convenience init?(contentsOf fileURL: URL!) {
        guard let fileURL else { return nil }
        self.init()
        let pathExtension = fileURL.pathExtension
        let type = pathExtension.isEmpty ? .data : (UTType(filenameExtension: pathExtension) ?? .data)
        registerFileRepresentation(forTypeIdentifier: type.identifier, fileOptions: [], visibility: .all) { done in
            done(fileURL, false, nil)
            return nil
        }
        let address = Data(fileURL.absoluteString.utf8)
        for type in [UTType.fileURL, .url] {
            registerDataRepresentation(forTypeIdentifier: type.identifier, visibility: .all) { done in
                done(address, nil)
                return nil
            }
        }
    }

    /// The file at `fileURL`, of `contentType` (`Foundation.NSItemProvider.init(contentsOf:contentType:openInPlace:coordinated:visibility:)`).
    public convenience init(contentsOf fileURL: URL, contentType: UTType?, openInPlace: Bool = false,
                            coordinated: Bool = false, visibility: NSItemProviderRepresentationVisibility = .all) {
        self.init()
        let type = contentType ?? UTType(filenameExtension: fileURL.pathExtension) ?? .data
        registerFileRepresentation(for: type, visibility: visibility, openInPlace: openInPlace) { done in
            done(fileURL, coordinated, nil)
            return nil
        }
    }

    // MARK: Registering

    /// Gives the data of `typeIdentifier` when it is asked for
    /// (`Foundation.NSItemProvider.registerDataRepresentation(forTypeIdentifier:visibility:loadHandler:)`).
    open func registerDataRepresentation(
        forTypeIdentifier typeIdentifier: String, visibility: NSItemProviderRepresentationVisibility,
        loadHandler: @escaping @Sendable (@escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?
    ) {
        add(Representation(type: typeIdentifier, visibility: visibility, load: .data(loadHandler)))
    }

    /// Gives a file of `typeIdentifier` when it is asked for
    /// (`Foundation.NSItemProvider.registerFileRepresentation(forTypeIdentifier:fileOptions:visibility:loadHandler:)`).
    open func registerFileRepresentation(
        forTypeIdentifier typeIdentifier: String, fileOptions: NSItemProviderFileOptions = [],
        visibility: NSItemProviderRepresentationVisibility,
        loadHandler: @escaping @Sendable (@escaping @Sendable (URL?, Bool, (any Error)?) -> Void) -> Progress?
    ) {
        add(Representation(type: typeIdentifier, visibility: visibility, load: .file(fileOptions, loadHandler)))
    }

    /// (`Foundation.NSItemProvider.registerDataRepresentation(for:visibility:loadHandler:)`)
    public func registerDataRepresentation(
        for contentType: UTType, visibility: NSItemProviderRepresentationVisibility = .all,
        loadHandler: @escaping @Sendable (@escaping (Data?, (any Error)?) -> Void) -> Progress?
    ) {
        registerDataRepresentation(forTypeIdentifier: contentType.identifier, visibility: visibility) { done in
            loadHandler(done)
        }
    }

    /// (`Foundation.NSItemProvider.registerFileRepresentation(for:visibility:openInPlace:loadHandler:)`)
    public func registerFileRepresentation(
        for contentType: UTType, visibility: NSItemProviderRepresentationVisibility = .all, openInPlace: Bool = false,
        loadHandler: @escaping @Sendable (@escaping (URL?, Bool, (any Error)?) -> Void) -> Progress?
    ) {
        registerFileRepresentation(
            forTypeIdentifier: contentType.identifier, fileOptions: openInPlace ? .openInPlace : [], visibility: visibility
        ) { done in
            loadHandler(done)
        }
    }

    /// As on the Mac, a type registered again keeps its place and takes the new content.
    private func add(_ representation: Representation) {
        lock.lock()
        defer { lock.unlock() }
        if let index = representations.firstIndex(where: { $0.type == representation.type }) {
            representations[index] = representation
        } else {
            representations.append(representation)
        }
    }

    private var registered: [Representation] {
        lock.lock()
        defer { lock.unlock() }
        return representations
    }

    // MARK: What it has

    /// The types it has, the first being the one preferred (`Foundation.NSItemProvider.registeredTypeIdentifiers`).
    open var registeredTypeIdentifiers: [String] { registered.map(\.type) }

    /// The types it has that are given as `fileOptions` say
    /// (`Foundation.NSItemProvider.registeredTypeIdentifiers(fileOptions:)`).
    open func registeredTypeIdentifiers(fileOptions: NSItemProviderFileOptions = []) -> [String] {
        registered.filter { !fileOptions.contains(.openInPlace) || $0.opensInPlace }.map(\.type)
    }

    /// (`Foundation.NSItemProvider.registeredContentTypes`)
    public var registeredContentTypes: [UTType] { registeredTypeIdentifiers.map(Self.contentType) }

    /// (`Foundation.NSItemProvider.registeredContentTypesForOpenInPlace`)
    public var registeredContentTypesForOpenInPlace: [UTType] {
        registeredTypeIdentifiers(fileOptions: .openInPlace).map(Self.contentType)
    }

    /// (`Foundation.NSItemProvider.registeredContentTypes(conformingTo:)`)
    public func registeredContentTypes(conformingTo contentType: UTType) -> [UTType] {
        registeredContentTypes.filter { $0.conforms(to: contentType) }
    }

    /// Whether it has a type that is `typeIdentifier` or a kind of it
    /// (`Foundation.NSItemProvider.hasItemConformingToTypeIdentifier(_:)`).
    open func hasItemConformingToTypeIdentifier(_ typeIdentifier: String) -> Bool {
        representation(conformingTo: typeIdentifier) != nil
    }

    /// (`Foundation.NSItemProvider.hasRepresentationConforming(toTypeIdentifier:fileOptions:)`)
    open func hasRepresentationConforming(
        toTypeIdentifier typeIdentifier: String, fileOptions: NSItemProviderFileOptions = []
    ) -> Bool {
        representation(conformingTo: typeIdentifier, fileOptions: fileOptions) != nil
    }

    /// The name of the file that the content goes in (`Foundation.NSItemProvider.suggestedName`).
    open var suggestedName: String? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return name
        }
        set {
            lock.lock()
            name = newValue
            lock.unlock()
        }
    }

    // MARK: Loading

    /// Gives `completionHandler`, away from the main thread, the data of `typeIdentifier` or of a type that is a kind
    /// of it (`Foundation.NSItemProvider.loadDataRepresentation(forTypeIdentifier:completionHandler:)`).
    @discardableResult
    open func loadDataRepresentation(
        forTypeIdentifier typeIdentifier: String,
        completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void
    ) -> Progress {
        let progress = Progress(totalUnitCount: 1)
        guard let found = representation(conformingTo: typeIdentifier) else {
            Self.later { completionHandler(nil, Self.unavailable(typeIdentifier, because: nil)) }
            return progress
        }
        Self.later {
            Self.data(of: found) { data, error in
                progress.completedUnitCount = 1
                if let data { completionHandler(data, nil) } else {
                    completionHandler(nil, Self.unavailable(typeIdentifier, because: error))
                }
            }
        }
        return progress
    }

    /// Gives `completionHandler` a copy of the file of `typeIdentifier`, which is gone after it
    /// (`Foundation.NSItemProvider.loadFileRepresentation(forTypeIdentifier:completionHandler:)`).
    @discardableResult
    open func loadFileRepresentation(
        forTypeIdentifier typeIdentifier: String,
        completionHandler: @escaping @Sendable (URL?, (any Error)?) -> Void
    ) -> Progress {
        loadFile(typeIdentifier, inPlace: false) { url, _, error in completionHandler(url, error) }
    }

    /// Gives `completionHandler` the file of `typeIdentifier` itself when it can be opened in place, and otherwise a
    /// copy (`Foundation.NSItemProvider.loadInPlaceFileRepresentation(forTypeIdentifier:completionHandler:)`).
    @discardableResult
    open func loadInPlaceFileRepresentation(
        forTypeIdentifier typeIdentifier: String,
        completionHandler: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void
    ) -> Progress {
        loadFile(typeIdentifier, inPlace: true, completionHandler: completionHandler)
    }

    /// (`Foundation.NSItemProvider.loadDataRepresentation(for:completionHandler:)`)
    @discardableResult
    public func loadDataRepresentation(
        for contentType: UTType, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void
    ) -> Progress {
        loadDataRepresentation(forTypeIdentifier: contentType.identifier, completionHandler: completionHandler)
    }

    /// (`Foundation.NSItemProvider.loadFileRepresentation(for:openInPlace:completionHandler:)`)
    @discardableResult
    public func loadFileRepresentation(
        for contentType: UTType, openInPlace: Bool = false,
        completionHandler: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void
    ) -> Progress {
        loadFile(contentType.identifier, inPlace: openInPlace, completionHandler: completionHandler)
    }

    private func loadFile(
        _ typeIdentifier: String, inPlace: Bool,
        completionHandler: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void
    ) -> Progress {
        let progress = Progress(totalUnitCount: 1)
        guard let found = representation(conformingTo: typeIdentifier) else {
            Self.later { completionHandler(nil, false, Self.unavailable(typeIdentifier, because: nil)) }
            return progress
        }
        Self.later {
            Self.file(of: found, inPlace: inPlace) { url, isInPlace, error in
                progress.completedUnitCount = 1
                guard let url else {
                    return completionHandler(nil, false, Self.unavailable(typeIdentifier, because: error))
                }
                completionHandler(url, isInPlace, nil)
                // The copy is the app's only while it is being handled.
                if !isInPlace { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
            }
        }
        return progress
    }

    // MARK: Inside

    /// The first type it has that is `typeIdentifier` or a kind of it.
    func representation(conformingTo typeIdentifier: String, fileOptions: NSItemProviderFileOptions = [])
    -> Representation? {
        let wanted = Self.contentType(typeIdentifier)
        return registered.first { representation in
            (!fileOptions.contains(.openInPlace) || representation.opensInPlace)
                && Self.contentType(representation.type).conforms(to: wanted)
        }
    }

    static func contentType(_ identifier: String) -> UTType { UTType(identifier) ?? UTType(importedAs: identifier) }

    /// The data of `representation`, read from its file when it is one.
    static func data(of representation: Representation, done: @escaping @Sendable (Data?, (any Error)?) -> Void) {
        switch representation.load {
        case let .data(load):
            _ = load { data, error in done(data, error) }
        case let .file(_, load):
            _ = load { url, _, error in
                guard let url else { return done(nil, error) }
                do { done(try Data(contentsOf: url), nil) } catch { done(nil, error) }
            }
        }
    }

    /// A file with the content of `representation`: the one it gives, or a copy, or one written from its data.
    static func file(of representation: Representation, inPlace: Bool,
                     done: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void) {
        switch representation.load {
        case let .data(load):
            _ = load { data, error in
                guard let data else { return done(nil, false, error) }
                do {
                    let url = try _TransferFiles.newFile(named: UUID().uuidString, type: contentType(representation.type))
                    try data.write(to: url)
                    done(url, false, nil)
                } catch {
                    done(nil, false, error)
                }
            }
        case let .file(options, load):
            _ = load { url, _, error in
                guard let url else { return done(nil, false, error) }
                if inPlace && options.contains(.openInPlace) { return done(url, true, nil) }
                do {
                    let copy = try _TransferFiles.newFolder().appendingPathComponent(url.lastPathComponent)
                    try FileManager.default.copyItem(at: url, to: copy)
                    done(copy, false, nil)
                } catch {
                    done(nil, false, error)
                }
            }
        }
    }

    /// As on the Mac, what was not given says only that the type could not be loaded.
    static func unavailable(_ typeIdentifier: String, because error: (any Error)?) -> NSError {
        var info: [String: Any] = [NSLocalizedDescriptionKey: "Cannot load representation of type \(typeIdentifier)"]
        if let error { info[NSUnderlyingErrorKey] = error }
        return NSError(domain: errorDomain, code: ErrorCode.itemUnavailableError.rawValue, userInfo: info)
    }

    /// Runs `work` away from the main thread, as the Mac gives what is loaded.
    static func later(_ work: @escaping @Sendable () -> Void) {
        DispatchQueue.global(qos: .userInitiated).async(execute: work)
    }
}

/// As on the Mac, an item provider is not sent between tasks.
@available(*, unavailable)
extension NSItemProvider: @unchecked Sendable {}

// MARK: - Transferable

extension NSItemProvider {
    /// Gives the value in each type it goes in (`CoreTransferable` `NSItemProvider.register(_:)`).
    public func register<T: Transferable>(_ transferable: @autoclosure @escaping @Sendable () -> T) {
        let value = transferable()
        if suggestedName == nil, let name = value.suggestedFilename { suggestedName = name }
        for entry in _transferEntries(of: T.self) where entry.exporting != nil && entry.allows(value) {
            let visibility: NSItemProviderRepresentationVisibility = switch entry.visibility.reach {
            case 0: .all
            case 1: .group
            default: .ownProcess
            }
            guard let export = entry.exporting else { continue }
            if entry.exportsFile {
                registerFileRepresentation(forTypeIdentifier: entry.contentType.identifier, visibility: visibility) { done in
                    Task {
                        do {
                            guard case let .file(url, _) = try await export(transferable()) else {
                                throw TransferableError.exportFailed
                            }
                            done(url, false, nil)
                        } catch {
                            done(nil, false, error)
                        }
                    }
                    return nil
                }
            } else {
                registerDataRepresentation(forTypeIdentifier: entry.contentType.identifier, visibility: visibility) { done in
                    Task {
                        do {
                            switch try await export(transferable()) {
                            case let .data(data): done(data, nil)
                            case let .file(url, _): done(try Data(contentsOf: url), nil)
                            }
                        } catch {
                            done(nil, error)
                        }
                    }
                    return nil
                }
            }
        }
    }

    /// Reads a value of `transferableType` from the first type it has that the value comes from
    /// (`CoreTransferable` `NSItemProvider.loadTransferable(type:completionHandler:)`).
    @discardableResult
    public func loadTransferable<T: Transferable>(
        type transferableType: T.Type, completionHandler: @escaping @Sendable (Result<T, any Error>) -> Void
    ) -> Progress {
        let progress = Progress(totalUnitCount: 1)
        var chosen: (entry: _TransferEntry<T>, representation: Representation)?
        for entry in _transferEntries(of: T.self) where entry.importing != nil {
            if let found = representation(conformingTo: entry.contentType.identifier) {
                chosen = (entry, found)
                break
            }
        }
        guard let chosen, let take = chosen.entry.importing else {
            Self.later { completionHandler(.failure(TransferableSupportError.importNotSupported)) }
            return progress
        }
        let representation = chosen.representation
        let finish: @Sendable (_TransferContent) -> Void = { content in
            Task {
                progress.completedUnitCount = 1
                do { completionHandler(.success(try await take(content))) } catch { completionHandler(.failure(error)) }
            }
        }
        Self.later {
            if chosen.entry.importsFile {
                Self.file(of: representation, inPlace: false) { url, isInPlace, error in
                    guard let url else { return completionHandler(.failure(Self.unavailable(representation.type, because: error))) }
                    finish(.file(url, isOriginal: isInPlace))
                }
            } else {
                Self.data(of: representation) { data, error in
                    guard let data else { return completionHandler(.failure(Self.unavailable(representation.type, because: error))) }
                    finish(.data(data))
                }
            }
        }
        return progress
    }
}

/// Why a value was not read from an item provider; the Mac gives the same name.
enum TransferableSupportError: Error {
    case importNotSupported
}
#endif
