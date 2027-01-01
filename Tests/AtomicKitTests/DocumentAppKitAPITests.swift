#if !canImport(AppKit)
import Testing
import Foundation
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

/// Documents and undo go through the API of AppKit: a controller says the class of each type and opens, finds and
/// names documents; a document reads its file, names its windows and closes with the last one; the undo manager of a
/// view is that of its window, and that of a window of a document is the document's.
@MainActor @Suite(.serialized) struct DocumentAppKitAPITests {
    private static let text = "public.plain-text"

    @MainActor final class TextDocument: AtomicKitPortable.NSDocument {
        var text = ""
        var closed = false

        override nonisolated func read(from data: Data, ofType typeName: String) throws {
            let read = String(decoding: data, as: UTF8.self)
            MainActor.assumeIsolated { text = read }
        }

        override func makeWindowControllers() {
            let window = AtomicKitPortable.NSWindow(contentRect: AtomicKitPortable.NSRect(x: 0, y: 0, width: 200, height: 100),
                                            styleMask: [.titled, .closable], backing: .buffered, defer: true)
            window.isReleasedWhenClosed = false
            addWindowController(AtomicKitPortable.NSWindowController(window: window))
        }

        override func close() {
            closed = true
            super.close()
        }
    }

    @MainActor final class Controller: AtomicKitPortable.NSDocumentController {
        override var defaultType: String? { DocumentAppKitAPITests.text }
        override func documentClass(forType typeName: String) -> AnyClass? {
            typeName == DocumentAppKitAPITests.text ? TextDocument.self : nil
        }
        override func typeForContents(of url: URL) throws -> String {
            url.pathExtension == "txt" ? DocumentAppKitAPITests.text : try super.typeForContents(of: url)
        }
    }

    private func file(_ name: String, _ contents: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try Data(contents.utf8).write(to: url)
        return url
    }

    @Test func theSharedControllerIsTheFirstOne() {
        let shared = AtomicKitPortable.NSDocumentController.shared
        #expect(AtomicKitPortable.NSDocumentController.shared === shared)
        #expect(Controller() !== shared || shared is Controller)
    }

    @Test func untitledDocumentsAreNumberedWithTheLowestFreeNumber() throws {
        let shared = AtomicKitPortable.NSDocumentController.shared
        let first = try TextDocument(type: Self.text), second = try TextDocument(type: Self.text)
        shared.addDocument(first)
        #expect(first.displayName == "Untitled")
        shared.addDocument(second)
        #expect(second.displayName == "Untitled 2")
        first.close()
        let third = try TextDocument(type: Self.text)
        shared.addDocument(third)
        #expect(third.displayName == "Untitled")
        second.close()
        third.close()
        #expect(!shared.documents.contains { $0 === first || $0 === second || $0 === third })
    }

    @Test func aDocumentIsReadFromItsFileAndFoundAgain() async throws {
        let controller = Controller()
        let url = try file("atomickit-document-test.txt", "hello")
        defer { try? FileManager.default.removeItem(at: url) }
        let (document, wasOpen) = try await controller.openDocument(withContentsOf: url, display: false)
        let text = try #require(document as? TextDocument)
        #expect(!wasOpen)
        #expect(text.text == "hello")
        #expect(text.fileURL == url && text.fileType == Self.text)
        #expect(text.displayName == "atomickit-document-test.txt")
        let (again, wasOpenAgain) = try await controller.openDocument(withContentsOf: url, display: false)
        #expect(again === document && wasOpenAgain)
        await #expect(throws: (any Error).self) {
            try await controller.openDocument(withContentsOf: URL(fileURLWithPath: "/nothing.bin"), display: false)
        }
        controller.removeDocument(document)
    }

    @Test func aViewUndoesWithItsWindow() {
        let window = AtomicKitPortable.NSWindow(contentRect: AtomicKitPortable.NSRect(x: 0, y: 0, width: 200, height: 100),
                                        styleMask: [.titled], backing: .buffered, defer: true)
        let view = AtomicKitPortable.NSView(frame: AtomicKitPortable.NSRect(x: 0, y: 0, width: 200, height: 100))
        window.contentView = view
        let manager = window.undoManager
        #expect(manager != nil)
        #expect(window.undoManager === manager, "the window keeps its own")
        #expect(view.undoManager === manager, "a view asks up the chain")
        #expect(AtomicKitPortable.NSView(frame: .zero).undoManager == nil, "a view with no window has none")
    }

    @Test func theWindowsOfADocumentNameItUndoWithItAndCloseIt() throws {
        let document = try TextDocument(type: Self.text)
        AtomicKitPortable.NSDocumentController.shared.addDocument(document)
        document.displayName = "Notes"
        document.makeWindowControllers()
        let controller = try #require(document.windowControllers.first)
        let window = try #require(controller.window)
        #expect(controller.document === document)
        #expect(window.windowController === controller)
        #expect(window.title == "Notes")
        #expect(window.undoManager === document.undoManager)
        window.close()
        #expect(document.closed, "the last window closes the document")
        #expect(document.windowControllers.isEmpty)
        #expect(!AtomicKitPortable.NSDocumentController.shared.documents.contains { $0 === document })
    }
}
#endif
