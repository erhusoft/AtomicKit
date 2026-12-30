import Foundation
#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif
#if canImport(AppKit)
import AppKit
#endif
#if canImport(WinSDK)
import WinSDK
#endif

// MARK: - NSSavePanel & NSOpenPanel

/// A panel that prompts the user for information about where to save a file (`AppKit.NSSavePanel`).
@MainActor @preconcurrency
open class NSSavePanel: NSPanel {
    public var nameFieldStringValue: String = ""
    public var directoryURL: URL?
    // Pending AppKit members: storage so that what an app writes can be read back.
    var pendingPrompt: String?
    var pendingCanCreateDirectories = true
    public var allowedContentTypeIdentifiers: [String] = []
    #if canImport(UniformTypeIdentifiers)
    public var allowedContentTypes: [UTType] = [] {
        didSet {
            allowedContentTypeIdentifiers = allowedContentTypes.map(\.identifier)
        }
    }
    #endif
    public var url: URL?

    /// When `true`, `begin` and `beginSheetModal` complete immediately with `headlessResponse` without invoking AppKit.
    public var isHeadless: Bool = false
    public var headlessResponse: NSApplication.ModalResponse = .cancel

    public init(headless: Bool = false) {
        self.isHeadless = headless
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 420),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
    }

    #if canImport(AppKit)
    /// Changes AppKit's panel before it is shown, for what has no property here.
    public var configure: ((AppKit.NSSavePanel) -> Void)?
    #endif

    open func begin(completionHandler handler: @escaping @MainActor (NSApplication.ModalResponse) -> Void) {
        if isHeadless {
            handler(headlessResponse)
            return
        }
        #if canImport(AppKit)
        let native = makeConfiguredNativePanel()
        native.begin { [weak self] response in
            MainActor.assumeIsolated {
                self?.captureNativeResult(from: native)
                handler(response == .OK ? .OK : .cancel)
            }
        }
        #elseif canImport(WinSDK)
        handler(runWindowsFileDialog(owner: NSApplication.shared.keyWindow?.hwnd))
        #else
        handler(headlessResponse)
        #endif
    }

    open func beginSheetModal(
        for sheetWindow: AnyObject,
        completionHandler handler: @escaping @MainActor (NSApplication.ModalResponse) -> Void
    ) {
        if isHeadless {
            handler(headlessResponse)
            return
        }
        #if canImport(AppKit)
        let native = makeConfiguredNativePanel()
        if let nsWindow = sheetWindow as? AppKit.NSWindow {
            native.beginSheetModal(for: nsWindow) { [weak self] response in
                MainActor.assumeIsolated {
                    self?.captureNativeResult(from: native)
                    handler(response == .OK ? .OK : .cancel)
                }
            }
        } else {
            native.begin { [weak self] response in
                MainActor.assumeIsolated {
                    self?.captureNativeResult(from: native)
                    handler(response == .OK ? .OK : .cancel)
                }
            }
        }
        #elseif canImport(WinSDK)
        let owner = (sheetWindow as? NSWindow)?.hwnd ?? NSApplication.shared.keyWindow?.hwnd
        handler(runWindowsFileDialog(owner: owner))
        #else
        handler(headlessResponse)
        #endif
    }

    /// Presents as a sheet on the current native key window if one exists, otherwise modally.
    public func beginModalOrSheetForKeyWindow(
        completionHandler handler: @escaping @MainActor (NSApplication.ModalResponse) -> Void
    ) {
        if isHeadless {
            handler(headlessResponse)
            return
        }
        #if canImport(AppKit)
        if let keyWindow = AppKit.NSApp?.keyWindow {
            beginSheetModal(for: keyWindow, completionHandler: handler)
            return
        }
        #endif
        begin(completionHandler: handler)
    }

    #if canImport(AppKit)
    fileprivate func makeConfiguredNativePanel() -> AppKit.NSSavePanel {
        let native = AppKit.NSSavePanel()
        configureNativePanel(native)
        return native
    }

    fileprivate func configureNativePanel(_ native: AppKit.NSSavePanel) {
        native.nameFieldStringValue = nameFieldStringValue
        if let directoryURL { native.directoryURL = directoryURL }
        if !title.isEmpty { native.title = title }
        if let pendingPrompt, !pendingPrompt.isEmpty { native.prompt = pendingPrompt }
        native.canCreateDirectories = pendingCanCreateDirectories
        #if canImport(UniformTypeIdentifiers)
        if !allowedContentTypes.isEmpty {
            native.allowedContentTypes = allowedContentTypes
        }
        #endif
        configure?(native)
    }

    fileprivate func captureNativeResult(from native: AppKit.NSSavePanel) {
        self.url = native.url
    }
    #elseif canImport(WinSDK)
    func runWindowsFileDialog(owner: HWND?) -> NSApplication.ModalResponse {
        var buffer = Array<WCHAR>(repeating: 0, count: 4096)
        for (i, unit) in nameFieldStringValue.utf16.prefix(buffer.count - 1).enumerated() { buffer[i] = unit }
        let filter = Array("All Files\0*.*\0\0".utf16)
        let initDir = directoryURL.map { Array($0.path.utf16) + [0] }
        let effectiveTitle = title.isEmpty ? (pendingPrompt ?? "") : title
        let titleBuf = effectiveTitle.isEmpty ? nil : Array(effectiveTitle.utf16) + [0]
        let ok: Bool = buffer.withUnsafeMutableBufferPointer { bufPtr in
            filter.withUnsafeBufferPointer { filterPtr in
                var ofn = OPENFILENAMEW()
                ofn.lStructSize = DWORD(MemoryLayout<OPENFILENAMEW>.size)
                ofn.hwndOwner = owner
                ofn.lpstrFilter = filterPtr.baseAddress
                ofn.lpstrFile = bufPtr.baseAddress
                ofn.nMaxFile = DWORD(bufPtr.count)
                var flags = DWORD(OFN_EXPLORER | OFN_OVERWRITEPROMPT | OFN_NOCHANGEDIR)
                if !pendingCanCreateDirectories { flags |= DWORD(OFN_PATHMUSTEXIST) }
                ofn.Flags = flags
                if let initDir {
                    return initDir.withUnsafeBufferPointer { dirPtr in
                        ofn.lpstrInitialDir = dirPtr.baseAddress
                        if let titleBuf {
                            return titleBuf.withUnsafeBufferPointer { tPtr in
                                ofn.lpstrTitle = tPtr.baseAddress
                                return GetSaveFileNameW(&ofn)
                            }
                        }
                        return GetSaveFileNameW(&ofn)
                    }
                }
                if let titleBuf {
                    return titleBuf.withUnsafeBufferPointer { tPtr in
                        ofn.lpstrTitle = tPtr.baseAddress
                        return GetSaveFileNameW(&ofn)
                    }
                }
                return GetSaveFileNameW(&ofn)
            }
        }
        guard ok else { return .cancel }
        let end = buffer.firstIndex(of: 0) ?? buffer.count
        let path = String(decoding: buffer[..<end], as: UTF16.self)
        guard !path.isEmpty else { return .cancel }
        self.url = URL(fileURLWithPath: path)
        return .OK
    }
    #endif
}

/// A panel that prompts the user to select a file or directory to open (`AppKit.NSOpenPanel`).
@MainActor @preconcurrency
open class NSOpenPanel: NSSavePanel {
    public var allowsMultipleSelection: Bool = false
    public var canChooseFiles: Bool = true
    public var canChooseDirectories: Bool = false
    public var urls: [URL] = []

    #if canImport(AppKit)
    override fileprivate func makeConfiguredNativePanel() -> AppKit.NSSavePanel {
        let native = AppKit.NSOpenPanel()
        configureNativePanel(native)
        native.allowsMultipleSelection = allowsMultipleSelection
        native.canChooseFiles = canChooseFiles
        native.canChooseDirectories = canChooseDirectories
        return native
    }

    override fileprivate func captureNativeResult(from native: AppKit.NSSavePanel) {
        super.captureNativeResult(from: native)
        if let open = native as? AppKit.NSOpenPanel {
            self.urls = open.urls
        }
    }
    #elseif canImport(WinSDK)
    override func runWindowsFileDialog(owner: HWND?) -> NSApplication.ModalResponse {
        var buffer = Array<WCHAR>(repeating: 0, count: 32_768)
        let filter = Array("All Files\0*.*\0\0".utf16)
        let initDir = directoryURL.map { Array($0.path.utf16) + [0] }
        let titleBuf = title.isEmpty ? nil : Array(title.utf16) + [0]
        var flags = DWORD(OFN_EXPLORER | OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR)
        if allowsMultipleSelection { flags |= DWORD(OFN_ALLOWMULTISELECT) }
        let ok: Bool = buffer.withUnsafeMutableBufferPointer { bufPtr in
            filter.withUnsafeBufferPointer { filterPtr in
                var ofn = OPENFILENAMEW()
                ofn.lStructSize = DWORD(MemoryLayout<OPENFILENAMEW>.size)
                ofn.hwndOwner = owner
                ofn.lpstrFilter = filterPtr.baseAddress
                ofn.lpstrFile = bufPtr.baseAddress
                ofn.nMaxFile = DWORD(bufPtr.count)
                ofn.Flags = flags
                if let initDir {
                    return initDir.withUnsafeBufferPointer { dirPtr in
                        ofn.lpstrInitialDir = dirPtr.baseAddress
                        if let titleBuf {
                            return titleBuf.withUnsafeBufferPointer { tPtr in
                                ofn.lpstrTitle = tPtr.baseAddress
                                return GetOpenFileNameW(&ofn)
                            }
                        }
                        return GetOpenFileNameW(&ofn)
                    }
                }
                if let titleBuf {
                    return titleBuf.withUnsafeBufferPointer { tPtr in
                        ofn.lpstrTitle = tPtr.baseAddress
                        return GetOpenFileNameW(&ofn)
                    }
                }
                return GetOpenFileNameW(&ofn)
            }
        }
        guard ok else { return .cancel }
        // Parse null-separated list: either single path, or directory\0file1\0file2\0\0
        var parts: [String] = []
        var start = 0
        while start < buffer.count, buffer[start] != 0 {
            let end = buffer[start...].firstIndex(of: 0) ?? buffer.count
            parts.append(String(decoding: buffer[start..<end], as: UTF16.self))
            start = end + 1
        }
        guard !parts.isEmpty else { return .cancel }
        if parts.count == 1 {
            let chosen = URL(fileURLWithPath: parts[0])
            self.url = chosen
            self.urls = [chosen]
        } else {
            let dir = URL(fileURLWithPath: parts[0], isDirectory: true)
            let chosen = parts.dropFirst().map { dir.appendingPathComponent($0) }
            self.urls = chosen
            self.url = chosen.first
        }
        return .OK
    }
    #endif
}

// MARK: - NSWorkspace

/// A workspace that can launch other apps and perform a variety of file-handling services (`AppKit.NSWorkspace`).
@MainActor @preconcurrency
public final class NSWorkspace {
    public static let shared = NSWorkspace()

    /// When `true`, `open(_:)` records URLs in `openedURLs` without invoking the OS launcher.
    public var isHeadless: Bool = false

    /// URLs passed to `open(_:)` (useful for headless testing).
    public private(set) var openedURLs: [URL] = []

    private init() {}

    @discardableResult
    public func open(_ url: URL) -> Bool {
        openedURLs.append(url)
        if isHeadless {
            return true
        }
        #if canImport(AppKit)
        return AppKit.NSWorkspace.shared.open(url)
        #elseif canImport(WinSDK)
        let verb = Array("open".utf16) + [0]
        let target = Array((url.isFileURL ? url.path : url.absoluteString).utf16) + [0]
        let result = verb.withUnsafeBufferPointer { v in
            target.withUnsafeBufferPointer { t in
                ShellExecuteW(nil, v.baseAddress, t.baseAddress, nil, nil, SW_SHOWNORMAL)
            }
        }
        return Int(bitPattern: result) > 32
        #else
        return false
        #endif
    }

    public func resetOpenedURLs() {
        openedURLs.removeAll()
    }
}
