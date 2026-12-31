import Foundation
import Testing
import AtomicUniformTypeIdentifiers
import AtomicCoreTransferable

/// The same answers as Foundation's `NSItemProvider` with CoreTransferable: on macOS this checks Apple's, on Windows ours.
@Suite struct NSItemProviderTests {
    struct Note: Codable, Transferable {
        var text: String
        static var transferRepresentation: some TransferRepresentation {
            CodableRepresentation(contentType: .json)
            ProxyRepresentation(exporting: \.text)
            DataRepresentation(exportedContentType: .rtf) { Data($0.text.utf8) }
                .suggestedFileName("Note.rtf")
                .visibility(.ownProcess)
        }
    }

    struct Sheet: Transferable {
        var text: String
        static var transferRepresentation: some TransferRepresentation {
            FileRepresentation(contentType: .plainText) { sheet in
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("provider-sheet.txt")
                try Data(sheet.text.utf8).write(to: url)
                return SentTransferredFile(url)
            } importing: { received in
                Sheet(text: try String(contentsOf: received.file, encoding: .utf8))
            }
        }
    }

    private func data(_ provider: NSItemProvider, _ type: String) async -> (text: String?, code: Int?, mainThread: Bool) {
        await withCheckedContinuation { done in
            _ = provider.loadDataRepresentation(forTypeIdentifier: type) { data, error in
                done.resume(returning: (data.map { String(decoding: $0, as: UTF8.self) }, (error as NSError?)?.code,
                                        Thread.isMainThread))
            }
        }
    }

    private func file(_ provider: NSItemProvider, _ type: String) async -> (name: String?, text: String?) {
        await withCheckedContinuation { done in
            _ = provider.loadFileRepresentation(forTypeIdentifier: type) { url, _ in
                done.resume(returning: (url?.lastPathComponent, url.flatMap { try? String(contentsOf: $0, encoding: .utf8) }))
            }
        }
    }

    private func value<T: Transferable>(_ type: T.Type, from provider: NSItemProvider) async -> T? {
        await withCheckedContinuation { done in
            _ = provider.loadTransferable(type: T.self) { result in done.resume(returning: try? result.get()) }
        }
    }

    private func textProvider() -> NSItemProvider {
        let provider = NSItemProvider()
        provider.registerDataRepresentation(forTypeIdentifier: UTType.utf8PlainText.identifier, visibility: .all) { done in
            done(Data("first".utf8), nil)
            return nil
        }
        provider.registerDataRepresentation(forTypeIdentifier: UTType.png.identifier, visibility: .ownProcess) { done in
            done(Data([1, 2]), nil)
            return nil
        }
        provider.registerDataRepresentation(forTypeIdentifier: UTType.utf8PlainText.identifier, visibility: .all) { done in
            done(Data("second".utf8), nil)
            return nil
        }
        return provider
    }

    @Test func aTypeRegisteredAgainKeepsItsPlace() {
        let provider = textProvider()
        #expect(provider.registeredTypeIdentifiers == ["public.utf8-plain-text", "public.png"])
        #expect(provider.registeredContentTypes == [.utf8PlainText, .png])
        #expect(provider.registeredContentTypes(conformingTo: .text) == [.utf8PlainText])
        #expect(provider.hasItemConformingToTypeIdentifier("public.plain-text"))
        #expect(provider.hasItemConformingToTypeIdentifier("public.image"))
        #expect(!provider.hasItemConformingToTypeIdentifier("public.json"))
        #expect(provider.suggestedName == nil)
    }

    @Test func whatIsLoadedIsTheLastRegisteredOfAKindOfTheType() async {
        let provider = textProvider()
        let loaded = await data(provider, "public.plain-text")
        #expect(loaded.text == "second")
        #expect(!loaded.mainThread)
        #expect(await data(provider, "public.json").code == NSItemProvider.ErrorCode.itemUnavailableError.rawValue)
        let file = await file(provider, "public.utf8-plain-text")
        #expect(file.name?.hasSuffix(".txt") == true)
        #expect(file.text == "second")
    }

    @Test func anErrorOfTheLoaderComesAsTheItemBeingUnavailable() async {
        let provider = NSItemProvider()
        provider.registerDataRepresentation(forTypeIdentifier: "public.data", visibility: .all) { done in
            done(nil, NSError(domain: "Mine", code: 7))
            return nil
        }
        let loaded = await withCheckedContinuation { done in
            _ = provider.loadDataRepresentation(forTypeIdentifier: "public.data") { _, error in
                done.resume(returning: error as NSError?)
            }
        }
        #expect(loaded?.domain == NSItemProvider.errorDomain)
        #expect(loaded?.code == NSItemProvider.ErrorCode.itemUnavailableError.rawValue)
    }

    @available(macOS 15.2, *)
    @Test func aTransferableValueGivesEachTypeItGoesIn() async {
        let provider = NSItemProvider()
        provider.register(Note(text: "n"))
        #expect(provider.registeredTypeIdentifiers == ["public.json", "public.utf8-plain-text", "public.rtf"])
        #expect(provider.suggestedName == "Note.rtf")
        #expect(await value(String.self, from: provider) == "n")
        #expect(await value(Note.self, from: provider)?.text == "n")
        // `Data` takes the first type that is data: the JSON.
        #expect(await value(Data.self, from: provider)?.count == 12)
        #expect(await data(provider, "public.rtf").text == "n")
        #expect(await value(URL.self, from: provider) == nil)
    }

    @available(macOS 15.2, *)
    @Test func aFileGoesAsAFile() async {
        let provider = NSItemProvider()
        provider.register(Sheet(text: "sh"))
        #expect(provider.registeredTypeIdentifiers == ["public.plain-text"])
        #expect(provider.registeredTypeIdentifiers(fileOptions: .openInPlace) == [])
        #expect(await data(provider, "public.plain-text").text == "sh")
        #expect(await file(provider, "public.plain-text").name == "provider-sheet.txt")
        #expect(await value(Sheet.self, from: provider)?.text == "sh")
        // A `String` is only taken from UTF-8 text, which plain text is not.
        #expect(await value(String.self, from: provider) == nil)
    }

    @Test func aFileOnDiskGoesAsItsTypeAndItsAddress() {
        let provider = NSItemProvider(contentsOf: URL(fileURLWithPath: "/nowhere/notes.txt"))
        #expect(provider?.registeredTypeIdentifiers == ["public.plain-text", "public.file-url", "public.url"])
    }
}
