#if !canImport(AppKit)
import Foundation
import Testing
import WinSDK
import AtomicGraphics
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

/// Whether the process has a desktop of its own: in a session of services its window station is a service one.
enum Desktop {
    static var isPresent: Bool {
        var name = [WCHAR](repeating: 0, count: 128)
        var needed: DWORD = 0
        guard GetUserObjectInformationW(GetProcessWindowStation(), Int32(2) /* UOI_NAME */, &name,
                                        DWORD(MemoryLayout<WCHAR>.size * name.count), &needed) else { return false }
        let station = String(decoding: name.prefix(while: { $0 != 0 }), as: UTF16.self)
        return !station.hasPrefix("Service-")
    }
}

/// A view that fills its bounds with a color through `drawingContext`.
@MainActor private final class WindowFill: NSView {
    let color: CGColor

    init(_ color: CGColor, _ frame: NSRect) {
        self.color = color
        super.init(frame: frame)
    }
    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = drawingContext else { return }
        context.setFillColor(color)
        context.fill(bounds)
    }
}

/// With a window of the system, drawn by Direct2D: what the content view holds is drawn where the view holds it, and
/// over it; a hidden view is not drawn; what a view with an opacity draws goes as one group; and a view that clips
/// shows what it holds inside its bounds only.
///
/// It needs a desktop to draw on: with none, as in a session of services, there is nothing to read.
@MainActor @Suite(.serialized, .enabled(if: Desktop.isPresent)) struct WindowDisplayTests {
    /// The windows of these tests are the ones of Windows, which come from its backend.


    private let background = CGColor(red: 0, green: 0, blue: 1, alpha: 1)
    private let red = CGColor(red: 1, green: 0, blue: 0, alpha: 1)
    private let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)

    /// What the window shows, in the coordinates of its content, as red, green and blue from 0 to 255.
    private func pixelsOf(_ window: NSWindow) throws -> (read: (Int, Int) -> [Int], scale: Double) {
        let hwnd = try #require(window.hwnd)
        var client = POINT(x: 0, y: 0)
        var frame = RECT()
        _ = ClientToScreen(hwnd, &client)
        _ = GetWindowRect(hwnd, &frame)
        let width = Int(frame.right - frame.left), height = Int(frame.bottom - frame.top)
        let scale = Double(GetDpiForWindow(hwnd)) / 96.0

        var info = BITMAPINFO()
        info.bmiHeader.biSize = DWORD(MemoryLayout<BITMAPINFOHEADER>.size)
        info.bmiHeader.biWidth = LONG(width)
        info.bmiHeader.biHeight = -LONG(height)
        info.bmiHeader.biPlanes = 1
        info.bmiHeader.biBitCount = 32
        info.bmiHeader.biCompression = DWORD(BI_RGB)
        let hdc = try #require(CreateCompatibleDC(nil))
        defer { _ = DeleteDC(hdc) }
        var bits: UnsafeMutableRawPointer?
        let bitmap = try #require(CreateDIBSection(hdc, &info, UINT(DIB_RGB_COLORS), &bits, nil, 0))
        defer { _ = DeleteObject(bitmap) }
        _ = SelectObject(hdc, bitmap)
        // The window is drawn by its composition, not by what it painted last: the whole of what it shows.
        #expect(PrintWindow(hwnd, hdc, UINT(2) /* PW_RENDERFULLCONTENT */))
        _ = GdiFlush()
        try #require(width > 0 && height > 0 && bits != nil, "the window shows something")
        // Kept: the bitmap goes with the function.
        let pixels = Array(UnsafeBufferPointer(start: try #require(bits).assumingMemoryBound(to: UInt32.self),
                                                count: width * height))
        let left = Int(client.x) - Int(frame.left), top = Int(client.y) - Int(frame.top)

        return ({ x, y in
            let column = min(width - 1, max(0, Int((Double(x) + 0.5) * scale) + left))
            let row = min(height - 1, max(0, Int((Double(y) + 0.5) * scale) + top))
            let value = pixels[row * width + column]
            return [Int((value >> 16) & 0xFF), Int((value >> 8) & 0xFF), Int(value & 0xFF)]
        }, scale)
    }

    private func expect(_ read: (Int, Int) -> [Int], _ color: CGColor, at x: Int, _ y: Int, sourceLocation: SourceLocation = #_sourceLocation) {
        let wanted = [Int((color.red * 255).rounded()), Int((color.green * 255).rounded()), Int((color.blue * 255).rounded())]
        let value = read(x, y)
        let isColor = zip(value, wanted).allSatisfy { abs($0 - $1) <= 3 }
        #expect(isColor, "at (\(x), \(y)) expected \(wanted), got \(value)", sourceLocation: sourceLocation)
    }

    /// Shows a window whose content view is `root`, drawn once, and hands its pixels over.
    private func windowShowing(_ root: NSView) throws -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 120, height: 120), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = root
        let hwnd = try #require(window.hwnd)
        _ = ShowWindow(hwnd, SW_SHOWNOACTIVATE)
        _ = RedrawWindow(hwnd, nil, nil, UINT(RDW_INVALIDATE | RDW_UPDATENOW | RDW_ALLCHILDREN))
        return window
    }

    @Test func theWindowShowsWhatItsContentViewHoldsAndHow() throws {
        let root = WindowFill(background, NSRect(x: 0, y: 0, width: 120, height: 120))
        let plain = WindowFill(red, NSRect(x: 10, y: 10, width: 20, height: 20))
        let hidden = WindowFill(CGColor(red: 0, green: 1, blue: 0, alpha: 1), NSRect(x: 50, y: 10, width: 20, height: 20))
        hidden.isHidden = true
        let half = WindowFill(white, NSRect(x: 10, y: 50, width: 20, height: 20))
        half.alphaValue = 0.5
        let opaque = WindowFill(red, NSRect(x: 2, y: 2, width: 4, height: 4))
        half.addSubview(opaque)
        let clipping = WindowFill(background, NSRect(x: 50, y: 50, width: 20, height: 20))
        clipping.clipsToBounds = true
        let beyond = WindowFill(red, NSRect(x: 10, y: 10, width: 20, height: 20))
        clipping.addSubview(beyond)
        for view in [plain, hidden, half, clipping] { root.addSubview(view) }

        let window = try windowShowing(root)
        defer { window.close() }
        let (read, _) = try pixelsOf(window)

        // Over blue, where the content view holds it; and over it, what the half view holds, as one group.
        expect(read, red, at: 15, 15)
        expect(read, background, at: 5, 15)
        // Hidden: nothing of it shows.
        expect(read, background, at: 55, 15)
        // Half over blue, and inside the group the red wins: not blue mixed twice.
        expect(read, CGColor(red: 0.5, green: 0.5, blue: 1, alpha: 1), at: 25, 65)
        expect(read, CGColor(red: 0.5, green: 0, blue: 0.5, alpha: 1), at: 13, 53)
        // Inside the bounds of the clipping view, and not past them.
        expect(read, red, at: 65, 65)
        expect(read, background, at: 72, 72)
    }
}
#endif
