// SPDX-License-Identifier: Apache-2.0
import AtomicKitPortable

/// The backend of Windows for AtomicKitPortable: it hands to the portable classes the pieces that the system does.
/// It goes in by itself when the program loads (`BackendLoad.cpp` in CAtomicKitWin), so an app calls nothing for it.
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
        NSWindow.platform = Win32WindowPlatform()
        NSScreen.mainScreenProvider = { Win32Screens.main() }
        CADisplayLink.engine = WindowsDisplayLinkEngine()
        NSApplication.platform = WindowsApplicationPlatform()
        NSPopover.presenter = WindowsPopoverPresenter()
        NSEvent.cursorLocationSource = { WindowsApplicationPlatform.cursorLocation() }
        NSEvent.modifierFlagsSource = { WindowsEventLoop.modifiers }
        NSWorkspace.accessibilityDisplay = Win32AccessibilityDisplay()
        // The fonts CoreText takes by itself, for characters a font lacks, are NSFonts, as on the Mac.
        NSFont.makeCoreTextFontsNSFonts()
    }
}

/// Called by the loader of CAtomicKitWin before main, on the thread of the program.
@_cdecl("atkwin_backend_loaded")
package func backendLoaded() {
    MainActor.assumeIsolated { Win32Backend.install() }
}
