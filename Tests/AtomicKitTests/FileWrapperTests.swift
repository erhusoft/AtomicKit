import Foundation
import Testing
import AtomicFoundationAdditions

/// The same answers as Foundation's `FileWrapper`: on macOS this checks Apple's, on Windows ours.
@Suite struct FileWrapperTests {
    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FileWrapperTests-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func aRegularFileHasItsContents() {
        let file = FileWrapper(regularFileWithContents: Data("hi".utf8))
        #expect(file.isRegularFile && !file.isDirectory && !file.isSymbolicLink)
        #expect(file.regularFileContents == Data("hi".utf8))
        #expect(file.preferredFilename == nil && file.filename == nil)
    }

    @Test func aNameTakenInAFolderGetsAnother() {
        let folder = FileWrapper(directoryWithFileWrappers: [:])
        #expect(folder.addRegularFile(withContents: Data("a".utf8), preferredFilename: "a.txt") == "a.txt")
        #expect(folder.addRegularFile(withContents: Data("b".utf8), preferredFilename: "a.txt") == "1__#$!@%!#__a.txt")
        let child = FileWrapper(regularFileWithContents: Data("c".utf8))
        child.preferredFilename = "c.txt"
        #expect(folder.addFileWrapper(child) == "c.txt")
        #expect(folder.keyForChildFileWrapper(child) == "c.txt")
        #expect(child.filename == nil)
        folder.removeFileWrapper(child)
        #expect(folder.fileWrappers?.keys.sorted() == ["1__#$!@%!#__a.txt", "a.txt"])
        #expect(folder.keyForChildFileWrapper(child) == nil)

        let made = FileWrapper(directoryWithFileWrappers: ["x.txt": FileWrapper(regularFileWithContents: Data())])
        #expect(made.fileWrappers?["x.txt"]?.preferredFilename == "x.txt")
    }

    @Test func aFolderIsWrittenAndReadBack() throws {
        let place = try folder()
        defer { try? FileManager.default.removeItem(at: place) }
        let folder = FileWrapper(directoryWithFileWrappers: [:])
        folder.addRegularFile(withContents: Data("a".utf8), preferredFilename: "a.txt")
        folder.addRegularFile(withContents: Data("c".utf8), preferredFilename: "c.txt")
        let url = place.appendingPathComponent("Pack")
        try folder.write(to: url, options: [], originalContentsURL: nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: url.path).sorted() == ["a.txt", "c.txt"])
        #expect(folder.filename == nil)
        // A folder takes the place of one that is there only when written `.atomic`; otherwise, as on the Mac, the one
        // there is deleted and the writing fails.
        try folder.write(to: url, options: .atomic, originalContentsURL: nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: url.path).sorted() == ["a.txt", "c.txt"])
        #expect { try folder.write(to: url, options: [], originalContentsURL: nil) } throws: { error in
            (error as NSError).code == CocoaError.fileWriteFileExists.rawValue
        }
        #expect(!FileManager.default.fileExists(atPath: url.path))
        try folder.write(to: url, options: [], originalContentsURL: nil)

        let read = try FileWrapper(url: url, options: .immediate)
        #expect(read.isDirectory)
        #expect(read.filename == "Pack" && read.preferredFilename == "Pack")
        #expect(read.fileWrappers?.keys.sorted() == ["a.txt", "c.txt"])
        #expect(read.fileWrappers?["c.txt"]?.regularFileContents == Data("c".utf8))
        #expect(read.fileWrappers?["c.txt"]?.filename == "c.txt")
        #expect(read.matchesContents(of: url))
        #expect(!read.matchesContents(of: place))
    }

    @Test func aRegularFileIsWrittenOverAndReadAgain() async throws {
        let place = try folder()
        defer { try? FileManager.default.removeItem(at: place) }
        let url = place.appendingPathComponent("one.txt")
        try Data("x".utf8).write(to: url)
        let file = try FileWrapper(url: url)
        #expect(file.filename == "one.txt" && file.regularFileContents == Data("x".utf8))
        #expect(file.fileAttributes[FileAttributeKey.size.rawValue] != nil)

        // As on the Mac, a regular file is read again only once the second it changed is another one, and it matches any
        // regular file there.
        try await Task.sleep(for: .milliseconds(1100))
        try Data("longer".utf8).write(to: url)
        #expect(file.matchesContents(of: url))
        try file.read(from: url)
        #expect(file.regularFileContents == Data("longer".utf8))

        let written = FileWrapper(regularFileWithContents: Data("w".utf8))
        try written.write(to: url, options: .atomic, originalContentsURL: nil)
        try written.write(to: url, options: [], originalContentsURL: nil)
        #expect(try Data(contentsOf: url) == Data("w".utf8))
        #expect(written.filename == nil)
    }

    @Test func aLinkAndAMissingFile() throws {
        let link = FileWrapper(symbolicLinkWithDestinationURL: URL(fileURLWithPath: "/tmp/target"))
        #expect(link.isSymbolicLink)
        #expect(link.symbolicLinkDestinationURL?.path == "/tmp/target")
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent("FileWrapperTests-nothing-here")
        #expect { try FileWrapper(url: missing) } throws: { error in
            (error as NSError).domain == NSCocoaErrorDomain && (error as NSError).code == CocoaError.fileReadNoSuchFile.rawValue
        }
    }
}
