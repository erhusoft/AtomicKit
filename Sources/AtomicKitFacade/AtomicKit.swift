// SPDX-License-Identifier: Apache-2.0
// AtomicKit es lo que AtomicCore y AtomicUI importan, y este es el único archivo que decide qué es en cada sistema.
// Hoy reexporta AtomicKitPortable en los dos. Con la opción 1, en macOS pasará a reexportar AppKit (K6) y en Windows
// seguirá siendo AtomicKitPortable con su backend de Win32.
@_exported import AtomicKitPortable
