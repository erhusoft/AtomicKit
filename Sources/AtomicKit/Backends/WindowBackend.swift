import Foundation
import AtomicGraphics

/// The surface operations that a window hands to its platform backend.
///
/// A window that has a backend uses it instead of the native window code, so the window logic can run on any platform
/// (for example a headless backend in tests) without creating an `HWND` or an `NSWindow`.
@MainActor
package protocol WindowBackend: AnyObject {
    /// Whether a window of the system stands behind it. The headless backend of the tests has none.
    var hostsNativeWindow: Bool { get }
    /// Shows the window on screen.
    func present()
    /// Releases the surface and closes the window.
    func close()
    /// Moves the window to a screen position.
    func move(to point: NSPoint)
    /// Resizes the content area to an already clamped size.
    func setContentSize(_ size: NSSize)
    /// Minimizes the window.
    func miniaturize()
    /// Zooms (maximizes or restores) the window.
    func zoom()
}

extension WindowBackend {
    package var hostsNativeWindow: Bool { false }
}
