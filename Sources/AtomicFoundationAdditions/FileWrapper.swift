#if !canImport(Darwin)
import Foundation

/// A file, a folder of them or a link, as it is on disk or as it will be written (`Foundation.FileWrapper`). It is the
/// one of Foundation on the Mac; the Foundation of Windows has none.
open class FileWrapper: NSObject {
    /// How a file wrapper is read (`Foundation.FileWrapper.ReadingOptions`).
    public struct ReadingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }

        /// Reads every file at once instead of when it is asked for.
        public static let immediate = ReadingOptions(rawValue: 1 << 0)
        /// Reads the files into memory instead of mapping them.
        public static let withoutMapping = ReadingOptions(rawValue: 1 << 1)
    }

    /// How a file wrapper is written (`Foundation.FileWrapper.WritingOptions`).
    public struct WritingOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }

        /// Writes to another place first and then moves it where it goes.
        public static let atomic = WritingOptions(rawValue: 1 << 0)
        /// Gives the wrappers inside the names they were written with.
        public static let withNameUpdating = WritingOptions(rawValue: 1 << 1)
    }

    private enum Content {
        case regular(Data)
        case directory([String: FileWrapper])
        case link(URL)
    }

    private var content: Content
    /// When the file had changed last as it was read, to know whether it changed since.
    private var readDate: Date?

    /// The name it would like to be written with (`Foundation.FileWrapper.preferredFilename`).
    open var preferredFilename: String?
    /// The name it was read or written with (`Foundation.FileWrapper.filename`).
    open var filename: String?
    /// What the system says of the file (`Foundation.FileWrapper.fileAttributes`).
    open var fileAttributes: [String: Any] = [:]

    /// A regular file with `contents` (`Foundation.FileWrapper.init(regularFileWithContents:)`).
    public init(regularFileWithContents contents: Data) {
        content = .regular(contents)
        super.init()
    }

    /// A folder with `childrenByPreferredName` in it (`Foundation.FileWrapper.init(directoryWithFileWrappers:)`).
    public init(directoryWithFileWrappers childrenByPreferredName: [String: FileWrapper]) {
        content = .directory([:])
        super.init()
        for (name, child) in childrenByPreferredName {
            if child.preferredFilename == nil { child.preferredFilename = name }
            add(child, as: name)
        }
    }

    /// A link to `url` (`Foundation.FileWrapper.init(symbolicLinkWithDestinationURL:)`).
    public init(symbolicLinkWithDestinationURL url: URL) {
        content = .link(url)
        super.init()
    }

    /// What is at `url` (`Foundation.FileWrapper.init(url:options:)`).
    public init(url: URL, options: ReadingOptions = []) throws {
        content = .regular(Data())
        super.init()
        try read(from: url, options: options)
        filename = url.lastPathComponent
        preferredFilename = url.lastPathComponent
    }

    // MARK: What it is

    /// (`Foundation.FileWrapper.isRegularFile`)
    open var isRegularFile: Bool {
        if case .regular = content { return true }
        return false
    }

    /// (`Foundation.FileWrapper.isDirectory`)
    open var isDirectory: Bool {
        if case .directory = content { return true }
        return false
    }

    /// (`Foundation.FileWrapper.isSymbolicLink`)
    open var isSymbolicLink: Bool {
        if case .link = content { return true }
        return false
    }

    /// What a regular file has. As on the Mac, asking it of anything else stops the program
    /// (`Foundation.FileWrapper.regularFileContents`).
    open var regularFileContents: Data? {
        guard case let .regular(data) = content else {
            fatalError("-[NSFileWrapper regularFileContents] *** this method is only for regular file type NSFileWrappers")
        }
        return data
    }

    /// Where a link leads (`Foundation.FileWrapper.symbolicLinkDestinationURL`).
    open var symbolicLinkDestinationURL: URL? {
        guard case let .link(url) = content else {
            fatalError("-[NSFileWrapper symbolicLinkDestinationURL] *** this method is only for symbolic link type NSFileWrappers")
        }
        return url
    }

    /// What a folder has, by name. As on the Mac, asking it of anything else stops the program
    /// (`Foundation.FileWrapper.fileWrappers`).
    open var fileWrappers: [String: FileWrapper]? {
        guard case let .directory(children) = content else {
            fatalError("-[NSFileWrapper fileWrappers] *** this method is only for directory type NSFileWrappers")
        }
        return children
    }

    // MARK: A folder's files

    /// Puts `child` in the folder, under its preferred name or another one if that is taken, and returns the name
    /// (`Foundation.FileWrapper.addFileWrapper(_:)`).
    @discardableResult
    open func addFileWrapper(_ child: FileWrapper) -> String {
        guard let name = child.preferredFilename ?? child.filename else {
            fatalError("-[NSFileWrapper addFileWrapper:] *** the file wrapper has no preferred filename")
        }
        return add(child, as: name)
    }

    /// Puts a regular file with `data` in the folder (`Foundation.FileWrapper.addRegularFile(withContents:preferredFilename:)`).
    @discardableResult
    open func addRegularFile(withContents data: Data, preferredFilename fileName: String) -> String {
        let child = FileWrapper(regularFileWithContents: data)
        child.preferredFilename = fileName
        return addFileWrapper(child)
    }

    /// Takes `child` out of the folder (`Foundation.FileWrapper.removeFileWrapper(_:)`).
    open func removeFileWrapper(_ child: FileWrapper) {
        guard case var .directory(children) = content, let key = keyForChildFileWrapper(child) else { return }
        children[key] = nil
        content = .directory(children)
    }

    /// The name `child` has in the folder (`Foundation.FileWrapper.keyForChildFileWrapper(_:)`).
    open func keyForChildFileWrapper(_ child: FileWrapper) -> String? {
        guard case let .directory(children) = content else { return nil }
        return children.first { $0.value === child }?.key
    }

    /// As on the Mac, a name already taken becomes `1__#$!@%!#__name`, then `2__…`.
    @discardableResult
    private func add(_ child: FileWrapper, as name: String) -> String {
        guard case var .directory(children) = content else {
            fatalError("-[NSFileWrapper addFileWrapper:] *** this method is only for directory type NSFileWrappers")
        }
        var key = name
        var number = 1
        while children[key] != nil {
            key = "\(number)__#$!@%!#__\(name)"
            number += 1
        }
        children[key] = child
        content = .directory(children)
        return key
    }

    // MARK: Disk

    /// Whether what is at `url` is still what was read (`Foundation.FileWrapper.matchesContents(of:)`). As on the Mac, a
    /// regular file matches any regular file that is there, changed or not.
    open func matchesContents(of url: URL) -> Bool {
        let manager = FileManager.default
        var isFolder: ObjCBool = false
        guard manager.fileExists(atPath: url.path, isDirectory: &isFolder) else { return false }
        switch content {
        case .regular:
            return !isFolder.boolValue
        case let .directory(children):
            guard isFolder.boolValue, let names = try? manager.contentsOfDirectory(atPath: url.path),
                  Set(names) == Set(children.keys) else { return false }
            return children.allSatisfy { $0.value.matchesContents(of: url.appendingPathComponent($0.key)) }
        case let .link(destination):
            return (try? manager.destinationOfSymbolicLink(atPath: url.path)) == destination.path
        }
    }

    /// Reads what is at `url` again. As on the Mac, a regular file is read again only when the second it changed is not
    /// the one read (`Foundation.FileWrapper.read(from:options:)`).
    open func read(from url: URL, options: ReadingOptions = []) throws {
        let manager = FileManager.default
        if isRegularFile, let readDate, let attributes = try? manager.attributesOfItem(atPath: url.path),
           ((attributes[.modificationDate] as? Date)?.timeIntervalSince1970).map(floor) == floor(readDate.timeIntervalSince1970) {
            return
        }
        let attributes: [FileAttributeKey: Any]
        do {
            attributes = try manager.attributesOfItem(atPath: url.path)
        } catch {
            throw CocoaError(.fileReadNoSuchFile, userInfo: [NSURLErrorKey: url, NSUnderlyingErrorKey: error])
        }
        fileAttributes = Dictionary(uniqueKeysWithValues: attributes.map { ($0.key.rawValue, $0.value) })
        readDate = attributes[.modificationDate] as? Date
        if (attributes[.type] as? FileAttributeType) == .typeSymbolicLink {
            content = .link(URL(fileURLWithPath: try manager.destinationOfSymbolicLink(atPath: url.path)))
        } else if (attributes[.type] as? FileAttributeType) == .typeDirectory {
            var children: [String: FileWrapper] = [:]
            for name in try manager.contentsOfDirectory(atPath: url.path) {
                children[name] = try FileWrapper(url: url.appendingPathComponent(name), options: options)
            }
            content = .directory(children)
        } else {
            content = .regular(try Data(contentsOf: url))
        }
    }

    /// Writes it at `url` (`Foundation.FileWrapper.write(to:options:originalContentsURL:)`). As on the Mac, a regular file
    /// takes the place of the one there; a folder does only when written `.atomic`, and otherwise the one there is
    /// deleted and the writing fails.
    open func write(to url: URL, options: WritingOptions = [], originalContentsURL: URL?) throws {
        let manager = FileManager.default
        switch content {
        case let .regular(data):
            try data.write(to: url, options: options.contains(.atomic) ? .atomic : [])
        case let .directory(children):
            if manager.fileExists(atPath: url.path) {
                if options.contains(.atomic) {
                    let aside = url.deletingLastPathComponent().appendingPathComponent(".\(url.lastPathComponent)-\(UUID().uuidString)")
                    try write(to: aside, options: options.subtracting(.atomic), originalContentsURL: originalContentsURL)
                    try manager.removeItem(at: url)
                    try manager.moveItem(at: aside, to: url)
                    return
                }
                try? manager.removeItem(at: url)
                throw CocoaError(.fileWriteFileExists, userInfo: [NSURLErrorKey: url])
            }
            try manager.createDirectory(at: url, withIntermediateDirectories: false)
            for (name, child) in children {
                try child.write(to: url.appendingPathComponent(name), options: options.subtracting(.atomic),
                                originalContentsURL: originalContentsURL?.appendingPathComponent(name))
                if options.contains(.withNameUpdating) { child.filename = name }
            }
        case let .link(destination):
            try manager.createSymbolicLink(atPath: url.path, withDestinationPath: destination.path)
        }
    }
}

/// As on the Mac, a file wrapper is not sent between tasks.
@available(*, unavailable)
extension FileWrapper: @unchecked Sendable {}
#endif
