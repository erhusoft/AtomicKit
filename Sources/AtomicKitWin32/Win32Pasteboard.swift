// SPDX-License-Identifier: Apache-2.0
import Foundation
import WinSDK
import AtomicKitPortable

/// The Windows clipboard, with the types other apps read: text (`CF_UNICODETEXT`), `PNG`, `HTML Format`,
/// `Rich Text Format` and files (`CF_HDROP`). Any other type goes as a format named by its identifier. The items as
/// they were given also go in a format of their own, so apps of AtomicKit read back the same items.
final class Win32Pasteboard: NSPasteboardSystemBackend {
    typealias Item = [(type: NSPasteboard.PasteboardType, data: Data)]

    private static func format(_ name: String) -> UINT { name.withCString(encodedAs: UTF16.self) { RegisterClipboardFormatW($0) } }
    private static let itemsFormat = format("com.atomickit.pasteboard-items")
    private static let pngFormat = format("PNG")
    private static let htmlFormat = format("HTML Format")
    private static let rtfFormat = format("Rich Text Format")
    private static let text = UINT(CF_UNICODETEXT), files = UINT(CF_HDROP)

    var changeCount: Int { Int(GetClipboardSequenceNumber()) }

    func clear() {
        guard OpenClipboard(nil) else { return }
        EmptyClipboard()
        CloseClipboard()
    }

    // MARK: Reading

    func items() -> [Item] {
        guard OpenClipboard(nil) else { return [] }
        defer { CloseClipboard() }
        return Self.items(from: Clipboard())
    }

    /// Where the formats are read from: the clipboard, or what a drag of OLE carries.
    protocol Source {
        /// The formats that it has, in its order.
        func formats() -> [UINT]
        /// What it has in `format`.
        func data(_ format: UINT) -> Data?
    }

    /// The clipboard, while it is open.
    private struct Clipboard: Source {
        func formats() -> [UINT] {
            var formats: [UINT] = [], format = EnumClipboardFormats(0)
            while format != 0 {
                formats.append(format)
                format = EnumClipboardFormats(format)
            }
            return formats
        }

        func data(_ format: UINT) -> Data? {
            guard IsClipboardFormatAvailable(format), let handle = GetClipboardData(format), let bytes = GlobalLock(handle)
            else { return nil }
            defer { GlobalUnlock(handle) }
            return Data(bytes: bytes, count: Int(GlobalSize(handle)))
        }
    }

    private static let link = format("UniformResourceLocatorW")

    /// The items of what `source` has, as the types of AppKit.
    static func items(from source: some Source) -> [Item] {
        if let data = source.data(itemsFormat), let items = decode(data) { return items }
        var first: Item = []
        if let string = source.data(text).map(Self.string(fromUTF16:)) { first.append((.string, Data(string.utf8))) }
        if let png = source.data(pngFormat) { first.append((.png, png)) }
        if let html = source.data(htmlFormat).flatMap(html(fromClipboard:)) { first.append((.html, html)) }
        if let rtf = source.data(rtfFormat) { first.append((.rtf, rtf)) }
        // A link that a browser drags.
        if let url = source.data(link).map(Self.string(fromUTF16:)).flatMap(URL.init(string:)), !url.isFileURL {
            first.append((.URL, Data(url.absoluteString.utf8)))
        }
        // The formats that other apps of AtomicKit named by a type identifier.
        for format in source.formats() where format >= 0xC000 {
            if let name = name(of: format), isTypeIdentifier(name), !first.contains(where: { $0.type.rawValue == name }),
               let data = source.data(format) {
                first.append((NSPasteboard.PasteboardType(name), data))
            }
        }
        // Each file is an item, as in the Finder; the first one also takes what else there is.
        var items: [Item] = (source.data(files).map(Self.files(fromDropFiles:)) ?? []).map {
            [(.fileURL, Data($0.absoluteString.utf8))]
        }
        if items.isEmpty { return first.isEmpty ? [] : [first] }
        items[0] += first
        return items
    }

    /// Text in UTF-16, up to its first zero.
    static func string(fromUTF16 data: Data) -> String {
        let units = stride(from: data.startIndex, to: data.endIndex - 1, by: 2).lazy
            .map { UInt16(data[$0]) | UInt16(data[$0 + 1]) << 8 }
            .prefix { $0 != 0 }
        return String(decoding: Array(units), as: UTF16.self)
    }

    /// The files of a `DROPFILES`: the paths after it, each ended by a zero, in UTF-16 when it says so.
    static func files(fromDropFiles data: Data) -> [URL] {
        guard data.count >= 20 else { return [] }
        func dword(_ at: Int) -> Int { (0..<4).reduce(0) { $0 | Int(data[data.startIndex + at + $1]) << (8 * $1) } }
        let start = dword(0), isWide = dword(16) != 0
        guard start >= 20, start < data.count else { return [] }
        let rest = data.dropFirst(start)
        let paths: [String]
        if isWide {
            let units = stride(from: rest.startIndex, to: rest.endIndex - 1, by: 2).map {
                UInt16(rest[$0]) | UInt16(rest[$0 + 1]) << 8
            }
            paths = units.split(separator: 0, omittingEmptySubsequences: false).prefix { !$0.isEmpty }
                .map { String(decoding: Array($0), as: UTF16.self) }
        } else {
            paths = rest.split(separator: 0, omittingEmptySubsequences: false).prefix { !$0.isEmpty }
                .map { String(decoding: Array($0), as: UTF8.self) }
        }
        return paths.map { URL(fileURLWithPath: $0) }
    }

    private static func name(of format: UINT) -> String? {
        var buffer = [WCHAR](repeating: 0, count: 256)
        let length = GetClipboardFormatNameW(format, &buffer, Int32(buffer.count))
        return length > 0 ? String(decoding: buffer[0..<Int(length)], as: UTF16.self) : nil
    }

    /// Whether a format name is a type identifier such as `com.example.note`, and not one of the system or of an app.
    static func isTypeIdentifier(_ name: String) -> Bool {
        !["com.atomickit.pasteboard-items", "com.atomickit.drag-number"].contains(name) && name.contains(".") && !name.contains(" ")
            && name.first.map { $0.isLetter } == true && !name.hasSuffix(".")
    }

    // MARK: Writing

    func write(_ items: [Item]) -> Bool {
        guard OpenClipboard(nil) else { return false }
        defer { CloseClipboard() }
        EmptyClipboard()
        return Self.formats(of: items).reduce(true) { done, entry in Self.put(entry.data, as: entry.format) && done }
    }

    /// The formats of the system for `items`, as the clipboard and a drag of OLE give them to other apps: the items as
    /// they are, for apps of AtomicKit; the text of all of them, a line each, as AppKit reads it; their files; and the
    /// other types of the first one.
    static func formats(of items: [Item]) -> [(format: UINT, data: Data)] {
        guard !items.isEmpty else { return [] }
        var formats: [(format: UINT, data: Data)] = [(itemsFormat, encode(items))]
        let strings = items.compactMap { item in item.first { $0.type == .string }.map { String(decoding: $0.data, as: UTF8.self) } }
        if !strings.isEmpty {
            formats.append((text, Data((strings.joined(separator: "\n").utf16 + [0]).flatMap { [UInt8($0 & 0xFF), UInt8($0 >> 8)] })))
        }
        let fileURLs = items.compactMap { item in
            item.first { $0.type == .fileURL }.flatMap { URL(string: String(decoding: $0.data, as: UTF8.self)) }
        }.filter(\.isFileURL)
        if !fileURLs.isEmpty { formats.append((files, dropFiles(fileURLs))) }
        for (type, data) in items[0] {
            switch type {
            case .string, .fileURL: continue
            case .png: formats.append((pngFormat, data))
            case .html: formats.append((htmlFormat, clipboardHTML(data)))
            case .rtf: formats.append((rtfFormat, data))
            case .URL:
                formats.append((format(type.rawValue), data))
                formats.append((link, Data((String(decoding: data, as: UTF8.self).utf16 + [0]).flatMap { [UInt8($0 & 0xFF), UInt8($0 >> 8)] })))
            default: formats.append((format(type.rawValue), data))
            }
        }
        return formats
    }

    private static func put(_ data: Data, as format: UINT) -> Bool {
        guard let handle = GlobalAlloc(UINT(GHND), SIZE_T(max(data.count, 1))) else { return false }
        guard let bytes = GlobalLock(handle) else { GlobalFree(handle); return false }
        data.withUnsafeBytes { if let base = $0.baseAddress { _ = memcpy(bytes, base, data.count) } }
        GlobalUnlock(handle)
        // When the clipboard takes the memory it owns it; otherwise it is still ours to free.
        if SetClipboardData(format, handle) == nil { GlobalFree(handle); return false }
        return true
    }

    /// `DROPFILES` and the paths after it, each ended by a zero and all by another.
    private static func dropFiles(_ urls: [URL]) -> Data {
        var data = Data()
        func dword(_ value: UInt32) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        dword(20)               // pFiles: where the paths begin
        dword(0); dword(0)      // pt
        dword(0)                // fNC
        dword(1)                // fWide
        for url in urls {
            for unit in url.withUnsafeFileSystemRepresentation({ String(cString: $0!) }).replacingOccurrences(of: "/", with: "\\").utf16 + [0] {
                withUnsafeBytes(of: unit.littleEndian) { data.append(contentsOf: $0) }
            }
        }
        data.append(contentsOf: [0, 0])
        return data
    }

    // MARK: Items of AtomicKit

    private struct Stored: Codable {
        var types: [String]
        var data: [Data]
    }

    /// Its length first, as the memory of the clipboard may be longer than what was put in it.
    static func encode(_ items: [Item]) -> Data {
        let stored = items.map { Stored(types: $0.map(\.type.rawValue), data: $0.map(\.data)) }
        let list = (try? PropertyListEncoder().encode(stored)) ?? Data()
        return withUnsafeBytes(of: UInt64(list.count).littleEndian) { Data($0) } + list
    }

    static func decode(_ data: Data) -> [Item]? {
        guard data.count >= 8 else { return nil }
        let length = data.prefix(8).enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) }
        guard length <= data.count - 8,
              let stored = try? PropertyListDecoder().decode([Stored].self, from: data.dropFirst(8).prefix(length))
        else { return nil }
        return stored.map { item in zip(item.types, item.data).map { (NSPasteboard.PasteboardType($0), $1) } }
    }

    // MARK: HTML

    /// The page in the format of the clipboard, with the header that says where it is.
    static func clipboardHTML(_ html: Data) -> Data {
        let page = String(decoding: html, as: UTF8.self)
        let hasBody = page.range(of: "<body", options: .caseInsensitive) != nil
        let document = hasBody ? page : "<html><body><!--StartFragment-->\(page)<!--EndFragment--></body></html>"
        let header = "Version:0.9\r\nStartHTML:0000000000\r\nEndHTML:0000000000\r\nStartFragment:0000000000\r\nEndFragment:0000000000\r\n"
        let bytes = Array(document.utf8), start = header.utf8.count
        func offset(of marker: String, after: Bool) -> Int {
            guard let range = document.range(of: marker) else { return after ? start : start + bytes.count }
            return start + document.utf8.distance(from: document.startIndex, to: after ? range.upperBound : range.lowerBound)
        }
        let fragmentStart = hasBody && document.range(of: "<!--StartFragment-->") == nil
            ? offset(of: ">", after: true) : offset(of: "<!--StartFragment-->", after: true)
        let fragmentEnd = hasBody && document.range(of: "<!--EndFragment-->") == nil
            ? start + bytes.count : offset(of: "<!--EndFragment-->", after: false)
        func ten(_ value: Int) -> String { String(repeating: "0", count: max(0, 10 - String(value).count)) + String(value) }
        let filled = "Version:0.9\r\nStartHTML:\(ten(start))\r\nEndHTML:\(ten(start + bytes.count))\r\n"
            + "StartFragment:\(ten(fragmentStart))\r\nEndFragment:\(ten(fragmentEnd))\r\n"
        return Data(filled.utf8) + Data(bytes) + Data([0])
    }

    /// The page that the clipboard has, without its header.
    static func html(fromClipboard data: Data) -> Data? {
        let bytes = data.prefix { $0 != 0 }
        let head = String(decoding: bytes.prefix(512), as: UTF8.self)
        func number(_ key: String) -> Int? {
            guard let range = head.range(of: key + ":") else { return nil }
            return Int(head[range.upperBound...].prefix { $0.isNumber })
        }
        guard let start = number("StartHTML"), start >= 0, start <= bytes.count else { return nil }
        let end = min(number("EndHTML").flatMap { $0 > start ? $0 : nil } ?? bytes.count, bytes.count)
        return Data(bytes[bytes.startIndex + start ..< bytes.startIndex + end])
    }
}
