// SPDX-License-Identifier: Apache-2.0
// AtomicKit es lo que AtomicCore y AtomicUI importan, y este es el único archivo que decide qué es en cada sistema.
// Hoy reexporta AtomicKitPortable en los dos. Con la opción 1, en macOS pasará a reexportar AppKit (K6) y en Windows
// seguirá siendo AtomicKitPortable con su backend de Win32.
#if canImport(AppKit)
@_exported import AppKit
#else
@_exported import AtomicKitPortable
#endif
// En Windows el backend de Win32 va enlazado (el target depende de él) pero no se reexporta: quien importa AtomicKit
// ve solo la API de AppKit. El backend se pone solo al cargar el programa (BackendLoad.cpp): como con AppKit, la app
// no llama a nada para tenerlo.
