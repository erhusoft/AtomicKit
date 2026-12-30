// SPDX-License-Identifier: Apache-2.0
import AtomicKitPortable

/// The backend of Windows for AtomicKitPortable: it hands to the portable classes the pieces that the system does.
/// AtomicKit installs it through `AtomicKitBackend.install()`.
@MainActor
package enum Win32Backend {
    private static var isInstalled = false

    /// Installs the pieces of Windows once; later calls do nothing.
    package static func install() {
        guard !isInstalled else { return }
        isInstalled = true
        NSAlert.presenter = Win32AlertPresenter()
        NSSavePanel.presenter = Win32FilePanelPresenter()
        NSWorkspace.opener = Win32WorkspaceOpener()
        NSStatusBar.backend = Win32StatusBarBackend()
        NSPasteboard.system = Win32Pasteboard()
        // These two are still in AtomicKitPortable (Backends/Win) until the window moves here (K1c, W4).
        NSApplication.platform = WindowsApplicationPlatform()
        NSPopover.presenter = WindowsPopoverPresenter()
        NSEvent.cursorLocationSource = { WindowsApplicationPlatform.cursorLocation() }
    }
}
