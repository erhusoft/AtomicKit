// `UTType` for the systems without UniformTypeIdentifiers, with the members of Apple's. The types come from a table of
// the ones the systems of Apple declare, plus those an app declares with `init(exportedAs:)` or `init(importedAs:)`.
// An extension or a MIME type that no type has gives a dynamic type, as on macOS.
#if !canImport(UniformTypeIdentifiers)
import Foundation

/// A kind of tag that names a type outside of its identifier (`UniformTypeIdentifiers.UTTagClass`).
public struct UTTagClass: RawRepresentable, Hashable, Sendable, CustomStringConvertible {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    /// The extensions of the file names, without the dot.
    public static let filenameExtension = UTTagClass(rawValue: "public.filename-extension")
    /// The MIME types.
    public static let mimeType = UTTagClass(rawValue: "public.mime-type")

    public var description: String { rawValue }
}

/// A type of data, of a file or of what is dragged or copied (`UniformTypeIdentifiers.UTType`).
public struct UTType: Hashable, Sendable, Codable, CustomStringConvertible, CustomDebugStringConvertible {
    /// The identifier, such as `public.plain-text`.
    public let identifier: String

    private init(declared identifier: String) { self.identifier = identifier }

    /// The type with `identifier`, if it is declared; `nil` otherwise.
    public init?(_ identifier: String) {
        guard let declaration = UTTypeRegistry.shared.declaration(of: identifier) else { return nil }
        self.init(declared: declaration.identifier)
    }

    /// A type that the app declares as its own.
    public init(exportedAs identifier: String, conformingTo parentType: UTType? = nil) {
        self.init(declaring: identifier, conformingTo: parentType)
    }

    /// A type that another app owns, which this one uses.
    public init(importedAs identifier: String, conformingTo parentType: UTType? = nil) {
        self.init(declaring: identifier, conformingTo: parentType)
    }

    private init(declaring identifier: String, conformingTo parentType: UTType?) {
        let registry = UTTypeRegistry.shared
        if let declaration = registry.declaration(of: identifier) {
            self.init(declared: declaration.identifier)
        } else {
            registry.declare(UTTypeDeclaration(identifier, [parentType?.identifier ?? "public.data"]))
            self.init(declared: identifier)
        }
    }

    /// The type of files with `filenameExtension`, which conforms to `supertype`. An extension that no type declares
    /// gives a dynamic type.
    public init?(filenameExtension: String, conformingTo supertype: UTType = .data) {
        self.init(tag: filenameExtension, tagClass: .filenameExtension, conformingTo: supertype)
    }

    /// The type of `mimeType`, which conforms to `supertype`. A MIME type that no type declares gives a dynamic type.
    public init?(mimeType: String, conformingTo supertype: UTType = .data) {
        self.init(tag: mimeType, tagClass: .mimeType, conformingTo: supertype)
    }

    /// The first type with `tag` in `tagClass` that conforms to `supertype`, or a dynamic one.
    public init?(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) {
        let tag = tag.hasPrefix(".") && tagClass == .filenameExtension ? String(tag.dropFirst()) : tag
        guard !tag.isEmpty else { return nil }
        if let found = UTType.types(tag: tag, tagClass: tagClass, conformingTo: supertype).first {
            self = found
            return
        }
        let identifier = "dyn.\(tagClass == .mimeType ? "mime" : "ext").\(tag.lowercased())"
        let declaration = UTTypeDeclaration(identifier, [supertype?.identifier ?? "public.data"],
                                            tagClass == .filenameExtension ? [tag] : [], tagClass == .mimeType ? [tag] : [])
        UTTypeRegistry.shared.declare(declaration)
        self.init(declared: identifier)
    }

    /// Every declared type with `tag` in `tagClass` that conforms to `supertype`.
    public static func types(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) -> [UTType] {
        UTTypeRegistry.shared.identifiers(tag: tag, tagClass: tagClass)
            .map(UTType.init(declared:))
            .filter { supertype.map($0.conforms(to:)) ?? true }
    }

    private var declaration: UTTypeDeclaration? { UTTypeRegistry.shared.declaration(of: identifier) }

    /// The extension that files of this type have, without the dot.
    public var preferredFilenameExtension: String? { declaration?.extensions.first }

    /// The MIME type of this type.
    public var preferredMIMEType: String? { declaration?.mimeTypes.first }

    /// The tags of this type, by their class.
    public var tags: [UTTagClass: [String]] {
        guard let declaration else { return [:] }
        var tags: [UTTagClass: [String]] = [:]
        if !declaration.extensions.isEmpty { tags[.filenameExtension] = declaration.extensions }
        if !declaration.mimeTypes.isEmpty { tags[.mimeType] = declaration.mimeTypes }
        return tags
    }

    /// What people read for this type.
    public var localizedDescription: String? { declaration?.description }

    /// The types this one conforms to, all the way up.
    public var supertypes: Set<UTType> {
        var found: Set<UTType> = []
        var pending = declaration?.parents ?? []
        while let next = pending.popLast() {
            guard let parent = UTType(next), found.insert(parent).inserted else { continue }
            pending += parent.declaration?.parents ?? []
        }
        return found
    }

    /// Whether the type is declared, by the system or by an app.
    public var isDeclared: Bool { declaration != nil && !isDynamic }

    /// Whether the type was made for a tag that no type declares.
    public var isDynamic: Bool { identifier.lowercased().hasPrefix("dyn.") }

    /// Whether the type is one of those of the `public` domain.
    public var isPublic: Bool { identifier.lowercased().hasPrefix("public.") }

    /// Whether the type is `type` or one of its subtypes.
    public func conforms(to type: UTType) -> Bool { self == type || supertypes.contains(type) }

    /// Whether `type` conforms to this one and is not it.
    public func isSupertype(of type: UTType) -> Bool { self != type && type.conforms(to: self) }

    /// Whether this type conforms to `type` and is not it.
    public func isSubtype(of type: UTType) -> Bool { self != type && conforms(to: type) }

    public var description: String { identifier }
    public var debugDescription: String { "<UTType \(identifier)>" }

    // Identifiers do not tell capital letters apart.
    public static func == (lhs: UTType, rhs: UTType) -> Bool {
        lhs.identifier.caseInsensitiveCompare(rhs.identifier) == .orderedSame
    }

    public func hash(into hasher: inout Hasher) { hasher.combine(identifier.lowercased()) }

    public init(from decoder: any Decoder) throws {
        let identifier = try decoder.singleValueContainer().decode(String.self)
        self = UTType(identifier) ?? UTType(importedAs: identifier)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(identifier)
    }
}

// MARK: - The types of the system

extension UTType {
    public static let item = UTType(declared: "public.item")
    public static let content = UTType(declared: "public.content")
    public static let compositeContent = UTType(declared: "public.composite-content")
    public static let diskImage = UTType(declared: "public.disk-image")
    public static let data = UTType(declared: "public.data")
    public static let directory = UTType(declared: "public.directory")
    public static let resolvable = UTType(declared: "com.apple.resolvable")
    public static let symbolicLink = UTType(declared: "public.symlink")
    public static let executable = UTType(declared: "public.executable")
    public static let aliasFile = UTType(declared: "com.apple.alias-file")
    public static let url = UTType(declared: "public.url")
    public static let fileURL = UTType(declared: "public.file-url")
    public static let text = UTType(declared: "public.text")
    public static let plainText = UTType(declared: "public.plain-text")
    public static let utf8PlainText = UTType(declared: "public.utf8-plain-text")
    public static let utf16ExternalPlainText = UTType(declared: "public.utf16-external-plain-text")
    public static let utf16PlainText = UTType(declared: "public.utf16-plain-text")
    public static let delimitedText = UTType(declared: "public.delimited-values-text")
    public static let commaSeparatedText = UTType(declared: "public.comma-separated-values-text")
    public static let tabSeparatedText = UTType(declared: "public.tab-separated-values-text")
    public static let utf8TabSeparatedText = UTType(declared: "public.utf8-tab-separated-values-text")
    public static let rtf = UTType(declared: "public.rtf")
    public static let html = UTType(declared: "public.html")
    public static let xml = UTType(declared: "public.xml")
    public static let yaml = UTType(declared: "public.yaml")
    public static let sourceCode = UTType(declared: "public.source-code")
    public static let cSource = UTType(declared: "public.c-source")
    public static let cHeader = UTType(declared: "public.c-header")
    public static let cPlusPlusSource = UTType(declared: "public.c-plus-plus-source")
    public static let cPlusPlusHeader = UTType(declared: "public.c-plus-plus-header")
    public static let objectiveCSource = UTType(declared: "public.objective-c-source")
    public static let swiftSource = UTType(declared: "public.swift-source")
    public static let script = UTType(declared: "public.script")
    public static let javaScript = UTType(declared: "com.netscape.javascript-source")
    public static let shellScript = UTType(declared: "public.shell-script")
    public static let pythonScript = UTType(declared: "public.python-script")
    public static let json = UTType(declared: "public.json")
    public static let propertyList = UTType(declared: "com.apple.property-list")
    public static let xmlPropertyList = UTType(declared: "com.apple.xml-property-list")
    public static let binaryPropertyList = UTType(declared: "com.apple.binary-property-list")
    public static let pdf = UTType(declared: "com.adobe.pdf")
    public static let rtfd = UTType(declared: "com.apple.rtfd")
    public static let flatRTFD = UTType(declared: "com.apple.flat-rtfd")
    public static let image = UTType(declared: "public.image")
    public static let jpeg = UTType(declared: "public.jpeg")
    public static let tiff = UTType(declared: "public.tiff")
    public static let gif = UTType(declared: "com.compuserve.gif")
    public static let png = UTType(declared: "public.png")
    public static let icns = UTType(declared: "com.apple.icns")
    public static let bmp = UTType(declared: "com.microsoft.bmp")
    public static let ico = UTType(declared: "com.microsoft.ico")
    public static let rawImage = UTType(declared: "public.camera-raw-image")
    public static let svg = UTType(declared: "public.svg-image")
    public static let heif = UTType(declared: "public.heif")
    public static let heic = UTType(declared: "public.heic")
    public static let webP = UTType(declared: "org.webmproject.webp")
    public static let audiovisualContent = UTType(declared: "public.audiovisual-content")
    public static let movie = UTType(declared: "public.movie")
    public static let video = UTType(declared: "public.video")
    public static let audio = UTType(declared: "public.audio")
    public static let quickTimeMovie = UTType(declared: "com.apple.quicktime-movie")
    public static let mpeg = UTType(declared: "public.mpeg")
    public static let mpeg2Video = UTType(declared: "public.mpeg-2-video")
    public static let mp3 = UTType(declared: "public.mp3")
    public static let mpeg4Movie = UTType(declared: "public.mpeg-4")
    public static let mpeg4Audio = UTType(declared: "public.mpeg-4-audio")
    public static let avi = UTType(declared: "public.avi")
    public static let aiff = UTType(declared: "public.aiff-audio")
    public static let wav = UTType(declared: "com.microsoft.waveform-audio")
    public static let midi = UTType(declared: "public.midi-audio")
    public static let folder = UTType(declared: "public.folder")
    public static let volume = UTType(declared: "public.volume")
    public static let package = UTType(declared: "com.apple.package")
    public static let bundle = UTType(declared: "com.apple.bundle")
    public static let framework = UTType(declared: "com.apple.framework")
    public static let application = UTType(declared: "com.apple.application")
    public static let applicationBundle = UTType(declared: "com.apple.application-bundle")
    public static let unixExecutable = UTType(declared: "public.unix-executable")
    public static let exe = UTType(declared: "com.microsoft.windows-executable")
    public static let archive = UTType(declared: "public.archive")
    public static let gzip = UTType(declared: "org.gnu.gnu-zip-archive")
    public static let bz2 = UTType(declared: "public.bzip2-archive")
    public static let zip = UTType(declared: "public.zip-archive")
    public static let spreadsheet = UTType(declared: "public.spreadsheet")
    public static let presentation = UTType(declared: "public.presentation")
    public static let database = UTType(declared: "public.database")
    public static let message = UTType(declared: "public.message")
    public static let contact = UTType(declared: "public.contact")
    public static let vCard = UTType(declared: "public.vcard")
    public static let calendarEvent = UTType(declared: "public.calendar-event")
    public static let emailMessage = UTType(declared: "com.apple.mail.email")
    public static let font = UTType(declared: "public.font")
    public static let bookmark = UTType(declared: "public.bookmark")
    public static let x509Certificate = UTType(declared: "public.x509-certificate")
    public static let epub = UTType(declared: "org.idpf.epub-container")
    public static let log = UTType(declared: "public.log")
}

// MARK: - Paths

extension URL {
    /// The URL with the extension of `contentType` added, if the type has one.
    public func appendingPathExtension(for contentType: UTType) -> URL {
        guard let pathExtension = contentType.preferredFilenameExtension, self.pathExtension.lowercased() != pathExtension
        else { return self }
        return appendingPathExtension(pathExtension)
    }

    /// The URL with `partialName` added, and the extension of `contentType` if the name has none.
    public func appendingPathComponent(_ partialName: String, conformingTo contentType: UTType) -> URL {
        appendingPathComponent(partialName).appendingPathExtension(for: contentType)
    }

    /// Adds the extension of `contentType`, if the type has one (`URL.appendPathExtension(for:)`).
    public mutating func appendPathExtension(for contentType: UTType) {
        self = appendingPathExtension(for: contentType)
    }

    /// Adds `partialName`, and the extension of `contentType` if the name has none
    /// (`URL.appendPathComponent(_:conformingTo:)`).
    public mutating func appendPathComponent(_ partialName: String, conformingTo contentType: UTType) {
        self = appendingPathComponent(partialName, conformingTo: contentType)
    }
}

// MARK: - Declarations

struct UTTypeDeclaration: Sendable {
    let identifier: String
    let parents: [String]
    let extensions: [String]
    let mimeTypes: [String]
    let description: String?

    init(_ identifier: String, _ parents: [String], _ extensions: [String] = [], _ mimeTypes: [String] = [],
         _ description: String? = nil) {
        self.identifier = identifier
        self.parents = parents
        self.extensions = extensions
        self.mimeTypes = mimeTypes
        self.description = description
    }
}

/// The declared types: those of the system and those the app adds.
final class UTTypeRegistry: @unchecked Sendable {
    static let shared = UTTypeRegistry()

    private let lock = NSLock()
    private var byIdentifier: [String: UTTypeDeclaration] = [:]
    private var byExtension: [String: [String]] = [:]
    private var byMIMEType: [String: [String]] = [:]

    private init() {
        for declaration in Self.system { add(declaration) }
    }

    func declaration(of identifier: String) -> UTTypeDeclaration? {
        lock.lock(); defer { lock.unlock() }
        return byIdentifier[identifier.lowercased()]
    }

    func declare(_ declaration: UTTypeDeclaration) {
        lock.lock(); defer { lock.unlock() }
        guard byIdentifier[declaration.identifier.lowercased()] == nil else { return }
        add(declaration)
    }

    func identifiers(tag: String, tagClass: UTTagClass) -> [String] {
        lock.lock(); defer { lock.unlock() }
        let found = tagClass == .filenameExtension ? byExtension[tag.lowercased()] : tagClass == .mimeType ? byMIMEType[tag.lowercased()] : nil
        return (found ?? []).filter { !$0.hasPrefix("dyn.") }
    }

    private func add(_ declaration: UTTypeDeclaration) {
        byIdentifier[declaration.identifier.lowercased()] = declaration
        for tag in declaration.extensions { byExtension[tag.lowercased(), default: []].append(declaration.identifier) }
        for tag in declaration.mimeTypes { byMIMEType[tag.lowercased(), default: []].append(declaration.identifier) }
    }

    /// The types that the systems of Apple declare and apps use the most, with what they conform to.
    private static let system: [UTTypeDeclaration] = [
        .init("public.item", []),
        .init("public.content", []),
        .init("public.composite-content", ["public.content"]),
        .init("public.data", ["public.item"], [], [], "data"),
        .init("public.directory", ["public.item"], [], [], "folder"),
        .init("com.apple.resolvable", []),
        .init("public.symlink", ["public.item", "com.apple.resolvable"], [], [], "symbolic link"),
        .init("public.executable", ["public.item"]),
        .init("com.apple.alias-file", ["public.data", "com.apple.resolvable"], [], [], "alias"),
        .init("public.archive", ["public.data"], [], [], "archive"),
        .init("public.disk-image", ["public.archive"], [], [], "disk image"),
        .init("public.url", ["public.data"], [], [], "URL"),
        .init("public.file-url", ["public.url"], [], [], "file URL"),
        .init("public.text", ["public.data", "public.content"], [], [], "text"),
        .init("public.plain-text", ["public.text"], ["txt", "text"], ["text/plain"], "plain text document"),
        .init("public.utf8-plain-text", ["public.plain-text"], [], ["text/plain;charset=utf-8"], "Unicode (UTF-8) text"),
        .init("public.utf16-external-plain-text", ["public.plain-text"], [], [], "Unicode (UTF-16) text"),
        .init("public.utf16-plain-text", ["public.plain-text"], [], ["text/plain;charset=utf-16"], "Unicode (UTF-16) text"),
        .init("public.delimited-values-text", ["public.text"]),
        .init("public.comma-separated-values-text", ["public.delimited-values-text"], ["csv"], ["text/csv"],
              "comma-separated values"),
        .init("public.tab-separated-values-text", ["public.delimited-values-text"], ["tsv"],
              ["text/tab-separated-values"], "tab-separated values"),
        .init("public.utf8-tab-separated-values-text", ["public.tab-separated-values-text"]),
        .init("public.rtf", ["public.text"], ["rtf"], ["text/rtf", "application/rtf"], "rich text document"),
        .init("public.html", ["public.text"], ["html", "htm"], ["text/html"], "HTML text"),
        .init("public.xml", ["public.text"], ["xml"], ["application/xml", "text/xml"], "XML text"),
        .init("public.yaml", ["public.text"], ["yml", "yaml"], ["application/x-yaml"], "YAML"),
        .init("public.source-code", ["public.plain-text"], [], [], "source code"),
        .init("public.c-source", ["public.source-code"], ["c"], [], "C source"),
        .init("public.c-header", ["public.source-code"], ["h"], [], "C header"),
        .init("public.c-plus-plus-source", ["public.source-code"], ["cpp", "cc", "cxx", "c++"], [], "C++ source"),
        .init("public.c-plus-plus-header", ["public.source-code"], ["hpp", "hh", "hxx"], [], "C++ header"),
        .init("public.objective-c-source", ["public.source-code"], ["m"], [], "Objective-C source"),
        .init("public.swift-source", ["public.source-code"], ["swift"], [], "Swift source"),
        .init("public.script", ["public.source-code"], [], [], "script"),
        .init("com.netscape.javascript-source", ["public.script"], ["js", "mjs"], ["text/javascript"], "JavaScript"),
        .init("public.shell-script", ["public.script"], ["sh", "command"], [], "shell script"),
        .init("public.python-script", ["public.shell-script"], ["py"], [], "Python script"),
        .init("public.json", ["public.text"], ["json"], ["application/json"], "JSON"),
        .init("com.apple.property-list", ["public.data"], ["plist"], [], "property list"),
        .init("com.apple.xml-property-list", ["public.xml", "com.apple.property-list"]),
        .init("com.apple.binary-property-list", ["com.apple.property-list"]),
        .init("com.adobe.pdf", ["public.data", "public.composite-content"], ["pdf"], ["application/pdf"], "PDF document"),
        .init("com.apple.package", ["public.directory"], [], [], "package"),
        .init("com.apple.rtfd", ["com.apple.package", "public.composite-content"], ["rtfd"], [], "rich text with attachments"),
        .init("com.apple.flat-rtfd", ["public.data", "public.composite-content"]),
        .init("public.image", ["public.data", "public.content"], [], [], "image"),
        .init("public.jpeg", ["public.image"], ["jpeg", "jpg", "jpe"], ["image/jpeg"], "JPEG image"),
        .init("public.tiff", ["public.image"], ["tiff", "tif"], ["image/tiff"], "TIFF image"),
        .init("com.compuserve.gif", ["public.image"], ["gif"], ["image/gif"], "GIF image"),
        .init("public.png", ["public.image"], ["png"], ["image/png"], "PNG image"),
        .init("com.apple.icns", ["public.image"], ["icns"], [], "Apple icon image"),
        .init("com.microsoft.bmp", ["public.image"], ["bmp"], ["image/bmp"], "Windows bitmap image"),
        .init("com.microsoft.ico", ["public.image"], ["ico"], ["image/vnd.microsoft.icon"], "Windows icon image"),
        .init("public.camera-raw-image", ["public.image"], [], [], "raw image"),
        .init("public.svg-image", ["public.image"], ["svg"], ["image/svg+xml"], "SVG image"),
        .init("public.heif-standard", ["public.image"]),
        .init("public.heif", ["public.heif-standard"], ["heif"], ["image/heif"], "HEIF image"),
        .init("public.heic", ["public.heif-standard"], ["heic"], ["image/heic"], "HEIC image"),
        .init("org.webmproject.webp", ["public.image"], ["webp"], ["image/webp"], "WebP image"),
        .init("public.audiovisual-content", ["public.data", "public.content"], [], [], "audiovisual content"),
        .init("public.movie", ["public.audiovisual-content"], [], [], "movie"),
        .init("public.video", ["public.movie"], [], [], "video"),
        .init("public.audio", ["public.audiovisual-content"], [], [], "audio"),
        .init("com.apple.quicktime-movie", ["public.movie"], ["mov", "qt"], ["video/quicktime"], "QuickTime movie"),
        .init("public.mpeg", ["public.movie"], ["mpg", "mpeg"], ["video/mpeg"], "MPEG movie"),
        .init("public.mpeg-2-video", ["public.video"], ["m2v"], [], "MPEG-2 video"),
        .init("public.mp3", ["public.audio"], ["mp3"], ["audio/mpeg"], "MP3 audio"),
        .init("public.mpeg-4", ["public.movie"], ["mp4"], ["video/mp4"], "MPEG-4 movie"),
        .init("public.mpeg-4-audio", ["public.mpeg-4", "public.audio"], ["m4a"], ["audio/mp4"], "MPEG-4 audio"),
        .init("public.avi", ["public.movie"], ["avi"], ["video/avi", "video/x-msvideo"], "AVI movie"),
        .init("public.aiff-audio", ["public.audio"], ["aiff", "aif"], ["audio/aiff"], "AIFF audio"),
        .init("com.microsoft.waveform-audio", ["public.audio"], ["wav", "wave"], ["audio/wav", "audio/x-wav"], "WAVE audio"),
        .init("public.midi-audio", ["public.audio"], ["mid", "midi"], ["audio/midi"], "MIDI audio"),
        .init("public.folder", ["public.directory"], [], [], "folder"),
        .init("public.volume", ["public.folder"], [], [], "volume"),
        .init("com.apple.bundle", ["public.directory"], [], [], "bundle"),
        .init("com.apple.framework", ["com.apple.bundle"], ["framework"], [], "framework"),
        .init("com.apple.application", ["public.executable"], [], [], "application"),
        .init("com.apple.application-bundle", ["com.apple.application", "com.apple.bundle", "com.apple.package"], ["app"],
              [], "application"),
        .init("public.unix-executable", ["public.data", "public.executable"], [], [], "Unix executable"),
        .init("com.microsoft.windows-executable", ["public.data", "public.executable"], ["exe"],
              ["application/x-msdownload"], "Windows executable"),
        .init("org.gnu.gnu-zip-archive", ["public.data", "public.archive"], ["gz", "gzip"], ["application/gzip"],
              "gzip archive"),
        .init("public.bzip2-archive", ["public.data", "public.archive"], ["bz2", "bzip2"], [], "bzip2 archive"),
        .init("com.pkware.zip-archive", ["public.data", "public.archive"]),
        .init("public.zip-archive", ["com.pkware.zip-archive"], ["zip"], ["application/zip"], "ZIP archive"),
        .init("public.spreadsheet", ["public.content"], [], [], "spreadsheet"),
        .init("public.presentation", ["public.composite-content"], [], [], "presentation"),
        .init("public.database", ["public.item"], [], [], "database"),
        .init("public.message", ["public.data"], [], [], "message"),
        .init("public.contact", ["public.data"], [], [], "contact"),
        .init("public.vcard", ["public.text", "public.contact"], ["vcf", "vcard"], ["text/vcard"], "vCard"),
        .init("public.calendar-event", ["public.content"], [], [], "calendar event"),
        .init("com.apple.mail.email", ["public.message"], [], [], "email message"),
        .init("public.font", ["public.data", "public.content"], [], [], "font"),
        .init("public.bookmark", ["public.data"], [], [], "bookmark"),
        .init("public.x509-certificate", ["public.data"], ["cer", "crt", "der"], ["application/x-x509-ca-cert"],
              "certificate"),
        .init("org.idpf.epub-container", ["public.data", "public.composite-content"], ["epub"],
              ["application/epub+zip"], "EPUB document"),
        .init("public.log", ["public.plain-text"], ["log"], [], "log file"),
    ]
}
#endif
