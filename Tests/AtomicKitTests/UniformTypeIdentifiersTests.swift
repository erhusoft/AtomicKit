import Foundation
import Testing
import AtomicUniformTypeIdentifiers

/// The same answers as UniformTypeIdentifiers: on macOS this checks Apple's `UTType`, on Windows ours.
@Suite struct UniformTypeIdentifiersTests {
    @Test func aTypeConformsToWhatItIsMadeOf() {
        #expect(UTType.png.conforms(to: .image))
        #expect(UTType.png.conforms(to: .data))
        #expect(UTType.png.conforms(to: .item))
        #expect(UTType.png.conforms(to: .png))
        #expect(!UTType.png.conforms(to: .text))
        #expect(UTType.zip.conforms(to: .archive))
        #expect(UTType.folder.conforms(to: .directory))
        #expect(UTType.json.conforms(to: .text))
        #expect(UTType.utf8PlainText.isSubtype(of: .plainText))
        #expect(UTType.text.isSupertype(of: .plainText))
        #expect(!UTType.text.isSubtype(of: .text))
        #expect(UTType.png.supertypes.contains(.image))
    }

    @Test func theTagsOfATypeNameItOutsideOfItsIdentifier() {
        #expect(UTType.plainText.preferredFilenameExtension == "txt")
        #expect(UTType.plainText.preferredMIMEType == "text/plain")
        #expect(UTType.pdf.preferredFilenameExtension == "pdf")
        #expect(UTType.jpeg.preferredMIMEType == "image/jpeg")
        #expect(UTType.utf8PlainText.preferredFilenameExtension == nil)
        #expect(UTType.utf16PlainText.preferredMIMEType == "text/plain;charset=utf-16")
        #expect(UTType.yaml.preferredFilenameExtension == "yml")
        #expect(UTType(filenameExtension: "json") == .json)
        #expect(UTType(filenameExtension: "PNG") == .png)
        #expect(UTType(mimeType: "image/jpeg") == .jpeg)
        #expect(UTType(filenameExtension: "txt", conformingTo: .text) == .plainText)
    }

    @Test func anIdentifierThatNobodyDeclaresHasNoType() {
        #expect(UTType("public.png") == .png)
        #expect(UTType("com.adobe.pdf") == .pdf)
        #expect(UTType("com.example.atomic.nobody-declares-this") == nil)
    }

    @Test func anExtensionThatNoTypeHasGivesADynamicType() throws {
        let type = try #require(UTType(filenameExtension: "atomicnotanextension"))
        #expect(type.isDynamic)
        #expect(!type.isDeclared)
        #expect(type.conforms(to: .data))
        #expect(type.preferredFilenameExtension == "atomicnotanextension")
        #expect(UTType.png.isDeclared)
        #expect(!UTType.png.isDynamic)
        #expect(UTType.png.isPublic)
        #expect(!UTType.pdf.isPublic)
    }

    @Test func anAppCanDeclareItsOwnTypes() {
        let type = UTType(exportedAs: "com.example.atomic.document", conformingTo: .json)
        #expect(type.identifier == "com.example.atomic.document")
        #expect(UTType(importedAs: "com.example.atomic.other").identifier == "com.example.atomic.other")
    }

    @Test func aTypeIsCodedAsItsIdentifier() throws {
        let data = try JSONEncoder().encode([UTType.png, .plainText])
        #expect(try JSONDecoder().decode([UTType].self, from: data) == [.png, .plainText])
        #expect(UTType.png.description == "public.png")
    }

    @Test func aPathTakesTheExtensionOfAType() {
        let folder = URL(fileURLWithPath: "/tmp/atomic")
        #expect(folder.appendingPathComponent("notes", conformingTo: .plainText).lastPathComponent == "notes.txt")
        #expect(folder.appendingPathComponent("notes.txt", conformingTo: .plainText).lastPathComponent == "notes.txt")
        #expect(folder.appendingPathComponent("photo").appendingPathExtension(for: .png).lastPathComponent == "photo.png")
        var url = folder
        url.appendPathComponent("notes", conformingTo: .plainText)
        #expect(url.lastPathComponent == "notes.txt")
        url = folder.appendingPathComponent("photo")
        url.appendPathExtension(for: .png)
        #expect(url.lastPathComponent == "photo.png")
    }
}
