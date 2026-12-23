import Foundation
#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif
#if canImport(AppKit)
import AppKit
#endif

// MARK: - NSSavePanel & NSOpenPanel

/// A panel that prompts the user for information about where to save a file (`AppKit.NSSavePanel`).
@MainActor @preconcurrency
open class NSSavePanel: NSPanel {
    public var nameFieldStringValue: String = ""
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
        #else
        return false
        #endif
    }

    public func resetOpenedURLs() {
        openedURLs.removeAll()
    }
}
