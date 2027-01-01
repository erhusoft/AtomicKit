import Foundation
import Testing
import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
#if os(Windows)
import WinSDK
@testable import AtomicKitWin32
#endif

/// The pasteboard answers as AppKit's, as measured on the Mac with `NSPasteboard.withUniqueName()`.
@Suite(.serialized) struct PasteboardAppKitAPITests {
    @Test func clearingChangesTheCountAndSettingDoesNot() {
        let board = NSPasteboard.withUniqueName()
        #expect(board.changeCount == 0 && board.types == [] && board.pasteboardItems?.count == 0)
        let cleared = board.clearContents()
        #expect(cleared == board.changeCount && cleared > 0)
        #expect(board.setString("hi", forType: .string))
        #expect(board.setData(Data([1, 2]), forType: .png))
        #expect(board.changeCount == cleared)
        #expect(board.pasteboardItems?.count == 1)
        #expect(board.types == [.string, .png])
        #expect(board.string(forType: .string) == "hi")
        #expect(board.addTypes([NSPasteboard.PasteboardType("com.example.a")], owner: nil) == cleared)
        #expect(board.data(forType: NSPasteboard.PasteboardType("com.example.a")) == nil)
    }

    @Test func objectsAreAddedAsItemsAndTheirTextIsReadALineEach() {
        let board = NSPasteboard.withUniqueName()
        board.clearContents()
        let one = NSPasteboardItem(), two = NSPasteboardItem()
        one.setString("one", forType: .string)
        two.setString("two", forType: .string)
        two.setData(Data([9]), forType: NSPasteboard.PasteboardType("com.example.b"))
        #expect(board.writeObjects([one, two]))
        #expect(board.pasteboardItems?.count == 2)
        #expect(board.types == [.string, NSPasteboard.PasteboardType("com.example.b")])
        #expect(board.string(forType: .string) == "one\ntwo")
        #expect(board.data(forType: NSPasteboard.PasteboardType("com.example.b")) == Data([9]))
        // Setting goes on the first item, and writing without clearing adds.
        board.setString("three", forType: .string)
        #expect(board.pasteboardItems?.map { $0.string(forType: .string) } == ["three", "two"])
        let four = NSPasteboardItem()
        four.setString("x", forType: .string)
        #expect(board.writeObjects([four]))
        #expect(board.string(forType: .string) == "three\ntwo\nx")
    }

    #if os(Windows)
    @Test func addressesAndTextAreWritten() {
        let board = NSPasteboard.withUniqueName()
        #expect(board.writeObjects([NSURL(fileURLWithPath: "C:\\Temp\\x y.txt"), "text" as NSString]))
        #expect(board.types == [.fileURL, .string])
        #expect(board.string(forType: .fileURL)?.hasSuffix("x%20y.txt") == true)
    }

    /// The clipboard of the system keeps the items, and gives other apps text, PNG, HTML and files.
    @Test func theClipboardOfWindowsKeepsTheItems() throws {
        let board = NSPasteboard.general
        let before = board.changeCount
        board.clearContents()
        #expect(board.changeCount != before)
        let one = NSPasteboardItem(), two = NSPasteboardItem()
        one.setString("one", forType: .string)
        one.setData(Data([1, 2, 3]), forType: .png)
        one.setData(Data("<b>one</b>".utf8), forType: .html)
        one.setData(Data([7, 7]), forType: NSPasteboard.PasteboardType("com.example.note"))
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("pasteboard test.txt")
        two.setString("two", forType: .string)
        two.setData(Data(file.absoluteString.utf8), forType: .fileURL)
        #expect(board.writeObjects([one, two]))
        // Another pasteboard object reads what the system has, as another app of AtomicKit would.
        let other = NSPasteboard(bridgesSystemPasteboard: true)
        let items = try #require(other.pasteboardItems)
        #expect(items.count == 2)
        #expect(items.first?.types == [.string, .png, .html, NSPasteboard.PasteboardType("com.example.note")])
        #expect(items.first?.data(forType: NSPasteboard.PasteboardType("com.example.note")) == Data([7, 7]))
        #expect(other.string(forType: .string) == "one\ntwo")
        board.clearContents()
        #expect(other.pasteboardItems?.isEmpty == true)
        #expect(other.setString("again", forType: .string))
        #expect(board.string(forType: .string) == "again")
    }

    /// What a drag of OLE carries is read the same way, from the `IDataObject` that it brings. The one of the clipboard
    /// stands for it here.
    @MainActor @Test func whatADragBringsIsReadFromItsDataObject() throws {
        let board = NSPasteboard.general
        board.clearContents()
        defer { board.clearContents() }
        let item = NSPasteboardItem()
        item.setString("dragged", forType: .string)
        item.setData(Data(repeating: 5, count: 100_000), forType: NSPasteboard.PasteboardType("com.example.big"))
        #expect(board.writeObjects([item]))
        let initialized = OleInitialize(nil)
        defer { if initialized >= 0 { OleUninitialize() } }
        var object: UnsafeMutablePointer<IDataObject>?
        let got = OleGetClipboard(&object)
        #expect(got >= 0, "OleInitialize \(String(UInt32(bitPattern: initialized), radix: 16)), OleGetClipboard \(String(UInt32(bitPattern: got), radix: 16))")
        let data = try #require(object)
        defer { _ = data.pointee.lpVtbl.pointee.Release(data) }
        let dragged = WindowsDnDRouter.Dragged(object: UnsafeMutableRawPointer(data))
        #expect(dragged.formats().contains(UINT(CF_UNICODETEXT)))
        let items = Win32Pasteboard.items(from: dragged)
        #expect(items.count == 1)
        #expect(items.first?.first { $0.type == .string }?.data == Data("dragged".utf8))
        #expect(items.first?.first { $0.type.rawValue == "com.example.big" }?.data.count == 100_000)
    }
    #endif
}
