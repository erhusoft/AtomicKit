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
// En Windows el backend de Win32 se pone solo al cargar el programa (BackendLoad.cpp): como con AppKit, la app no
// llama a nada para tenerlo.
