import Foundation
#if canImport(AppKit)
import AppKit
#endif

// MARK: - NSColorPanel

/// A standard user interface for selecting color in an app (`AppKit.NSColorPanel`).
@MainActor @preconcurrency
open class NSColorPanel: NSPanel {
    public static let shared = NSColorPanel()

    public var showsAlpha: Bool = true
    public var color: NSColor = .white
    public var onColorChange: ((NSColor) -> Void)?

    /// When `true`, `present(...)` stays purely in-memory without invoking `AppKit.NSColorPanel`.
    public var isHeadless: Bool = false

    #if canImport(AppKit)
    private lazy var nativeBridge = _NativeColorPanelAdapter()
    #endif

    public init(headless: Bool = false) {
        self.isHeadless = headless
        super.init(
            contentRect: NSRect(x: 100, y: 100, width: 240, height: 360),
            styleMask: [.titled, .closable, .resizable, .utilityWindow],
            backing: .buffered,
            defer: false
        )
    }

    /// Shows the color panel initialized with `initial` and invokes `onChange` whenever the user picks a new color.
    open func present(
        initial: NSColor,
        supportsOpacity: Bool,
        onChange: @escaping (NSColor) -> Void
    ) {
        self.showsAlpha = supportsOpacity
        self.color = initial
        self.onColorChange = onChange
        if isHeadless {
            self.isVisible = true
            return
        }
        #if canImport(AppKit)
        nativeBridge.present(initial: initial, supportsOpacity: supportsOpacity) { [weak self] picked in
            self?.color = picked
            self?.onColorChange?(picked)
        }
        #else
        self.isVisible = true
        #endif
    }

    /// Simulates a user color selection (useful in headless tests and non-macOS backends).
    public func selectColor(_ newColor: NSColor) {
        self.color = newColor
        onColorChange?(newColor)
    }
}

#if canImport(AppKit)
@MainActor
private final class _NativeColorPanelAdapter: NSObject {
    private var onChange: ((NSColor) -> Void)?

    func present(initial: NSColor, supportsOpacity: Bool, onChange: @escaping (NSColor) -> Void) {
        self.onChange = onChange
        let panel = AppKit.NSColorPanel.shared
        panel.showsAlpha = supportsOpacity
        panel.color = AppKit.NSColor(
            srgbRed: initial.redComponent,
            green: initial.greenComponent,
            blue: initial.blueComponent,
            alpha: initial.alphaComponent
        )
        panel.setTarget(self)
        panel.setAction(#selector(colorDidChange(_:)))
        panel.orderFront(nil)
    }

    @objc private func colorDidChange(_ sender: AppKit.NSColorPanel) {
        guard let rgb = sender.color.usingColorSpace(.sRGB) else { return }
        onChange?(NSColor(
            red: Double(rgb.redComponent),
            green: Double(rgb.greenComponent),
            blue: Double(rgb.blueComponent),
            alpha: Double(rgb.alphaComponent)
        ))
    }
}
#endif

// MARK: - NSColorSampler

/// An interface for sampling a color from anywhere on screen (`AppKit.NSColorSampler`).
@MainActor @preconcurrency
open class NSColorSampler {
    /// When `true`, `show(selectionHandler:)` immediately returns `headlessColor` without invoking AppKit.
    public var isHeadless: Bool
    public var headlessColor: NSColor?

    public init(headless: Bool = false, headlessColor: NSColor? = nil) {
        self.isHeadless = headless
        self.headlessColor = headlessColor
    }

    open func show(selectionHandler: @escaping @MainActor (NSColor?) -> Void) {
        if isHeadless {
            selectionHandler(headlessColor)
            return
        }
        #if canImport(AppKit)
        let native = AppKit.NSColorSampler()
        native.show { sampled in
            MainActor.assumeIsolated {
                guard let rgb = sampled?.usingColorSpace(.sRGB) else {
                    selectionHandler(nil)
                    return
                }
                selectionHandler(NSColor(
                    red: Double(rgb.redComponent),
                    green: Double(rgb.greenComponent),
                    blue: Double(rgb.blueComponent),
                    alpha: Double(rgb.alphaComponent)
                ))
            }
        }
        #else
        selectionHandler(headlessColor)
        #endif
    }
}
