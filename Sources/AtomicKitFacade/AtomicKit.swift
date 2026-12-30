// SPDX-License-Identifier: Apache-2.0
// AtomicKit es lo que AtomicCore y AtomicUI importan, y este es el único archivo que decide qué es en cada sistema.
// Hoy reexporta AtomicKitPortable en los dos. Con la opción 1, en macOS pasará a reexportar AppKit (K6) y en Windows
// seguirá siendo AtomicKitPortable con su backend de Win32.
@_exported import AtomicKitPortable
#if canImport(AtomicKitWin32)
// De paso, hasta que AtomicUI deje de usar la API propia de Windows (WindowsMenu, WindowsKeyboard, .hwnd…) y use
// solo la de AppKit: entonces deja de reexportarse.
@_exported import AtomicKitWin32
#endif

/// The backend of the system under AtomicKit.
///
/// On Windows the portable classes need the backend of Win32 to show alerts, windows and the rest of what the system
/// does; on macOS the system is AppKit itself, and there is nothing to install. Call `install()` once, before the
/// first window or alert: AtomicUI does it when the app starts.
@MainActor
public enum AtomicKitBackend {
    /// Installs the backend of the system; later calls do nothing.
    public static func install() {
        #if canImport(AtomicKitWin32)
        Win32Backend.install()
        #endif
    }
}
