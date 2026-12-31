import Foundation
import Testing
import AtomicUniformTypeIdentifiers
import AtomicCoreTransferable

/// The same answers as CoreTransferable: on macOS this checks Apple's `Transferable`, on Windows ours.
@Suite struct CoreTransferableTests {
    struct Note: Codable, Transferable, Equatable {
        var text: String
        static var transferRepresentation: some TransferRepresentation {
            CodableRepresentation(contentType: .json)
            ProxyRepresentation(exporting: \.text)
        }
    }

    struct Hidden: Transferable {
        var text: String
        static var transferRepresentation: some TransferRepresentation {
            DataRepresentation(contentType: .plainText) { Data($0.text.utf8) } importing: {
                Hidden(text: String(decoding: $0, as: UTF8.self))
            }
            .visibility(.ownProcess)
            DataRepresentation(exportedContentType: .rtf) { Data($0.text.utf8) }
                .exportingCondition { !$0.text.isEmpty }
                .suggestedFileName("Hidden.rtf")
        }
    }

    struct Sheet: Transferable {
        var text: String
        static var transferRepresentation: some TransferRepresentation {
            FileRepresentation(contentType: .plainText) { sheet in
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("sheet.txt")
                try Data(sheet.text.utf8).write(to: url)
                return SentTransferredFile(url)
            } importing: { received in
                Sheet(text: try String(contentsOf: received.file, encoding: .utf8) + (received.isOriginalFile ? "!" : "?"))
            }
        }
    }

    @available(macOS 15.2, *)
    @Test func theValuesOfFoundationSayTheirTypes() {
        #expect(String.exportedContentTypes() == [.utf8PlainText])
        #expect(String.importedContentTypes() == [.utf8PlainText])
        #expect(Data.exportedContentTypes() == [.data])
        #expect(URL.importedContentTypes() == [.url, .fileURL])
        #expect(URL(string: "https://example.com")!.exportedContentTypes() == [.url])
        #expect(URL(fileURLWithPath: "/tmp/a").exportedContentTypes() == [.url, .fileURL])
    }

    @available(macOS 15.2, *)
    @Test func representationsGoInTheOrderWritten() async throws {
        #expect(Note.exportedContentTypes() == [.json, .utf8PlainText])
        // The proxy's types are said to be imported even though it only exports.
        #expect(Note.importedContentTypes() == [.json, .utf8PlainText])
        #expect(String(decoding: try await Note(text: "a").exported(as: nil), as: UTF8.self) == #"{"text":"a"}"#)
        #expect(String(decoding: try await Note(text: "a").exported(as: .utf8PlainText), as: UTF8.self) == "a")
        #expect(try await Note(importing: Data(#"{"text":"z"}"#.utf8), contentType: .json) == Note(text: "z"))
        await #expect(throws: (any Error).self) { try await Note(importing: Data("a".utf8), contentType: .utf8PlainText) }
    }

    @available(macOS 15.2, *)
    @Test func visibilityConditionAndName() {
        #expect(Hidden.exportedContentTypes() == [.rtf])
        #expect(Hidden.exportedContentTypes(visibility: .ownProcess) == [.plainText, .rtf])
        #expect(Hidden.importedContentTypes() == [.plainText])
        #expect(Hidden(text: "").exportedContentTypes() == [])
        #expect(Hidden(text: "x").exportedContentTypes() == [.rtf])
        #expect(Hidden(text: "x").suggestedFilename == "Hidden.rtf")
        #expect(Note(text: "x").suggestedFilename == nil)
    }

    @available(macOS 15.2, *)
    @Test func onlyTheTypeItselfIsGiven() async throws {
        #expect(String(decoding: try await "hé".exported(as: .utf8PlainText), as: UTF8.self) == "hé")
        #expect(try await "hé".exported(as: nil).count == 3)
        await #expect(throws: (any Error).self) { try await "hé".exported(as: .plainText) }
        await #expect(throws: (any Error).self) { try await Data([1]).exported(as: .png) }
        await #expect(throws: (any Error).self) { try await String(importing: Data("a".utf8), contentType: .plainText) }
        await #expect(throws: (any Error).self) { try await Hidden(text: "").exported(as: .rtf) }
        #expect(try await String(importing: Data("abc".utf8), contentType: nil) == "abc")
        #expect(try await URL(importing: Data("https://x.y".utf8), contentType: .url) == URL(string: "https://x.y"))
    }

    @available(macOS 15.2, *)
    @Test func filesAreWrittenAndRead() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("CoreTransferableTests-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let text = try await "hola".export(to: folder, contentType: nil)
        #expect(text.pathExtension == "txt")
        #expect(try String(contentsOf: text, encoding: .utf8) == "hola")
        #expect(try await Data([1]).export(to: folder, contentType: nil).pathExtension == "")
        await #expect(throws: (any Error).self) { try await "hola".export(to: folder, contentType: .plainText) }

        // A file keeps its name, and takes another one when the name is taken.
        let sheet = try await Sheet(text: "s").export(to: folder, contentType: nil)
        #expect(sheet.lastPathComponent == "sheet.txt")
        let again = try await Sheet(text: "s").export(to: folder, contentType: nil)
        #expect(again.lastPathComponent.hasPrefix("sheet-") && again.pathExtension == "txt", "\(again.lastPathComponent)")
        #expect(String(decoding: try await Sheet(text: "d").exported(as: nil), as: UTF8.self) == "d")

        let source = folder.appendingPathComponent("source.txt")
        try Data("from file".utf8).write(to: source)
        #expect(try await Sheet(importing: source, contentType: nil).text == "from file!")
        // What goes only as data is not taken from a file.
        await #expect(throws: (any Error).self) { try await String(importing: source, contentType: nil) }

        let seen = try await "x".withExportedFile(contentType: nil) { url in
            (url.pathExtension, FileManager.default.fileExists(atPath: url.path))
        }
        #expect(seen == ("txt", true))
    }
}
