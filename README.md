# AtomicKit

Part of the **Atomic SDK**, `AtomicKit` provides an AppKit-compatible API for platform controls, windowing, and application integration on **Windows** (backed by **Win32**) alongside native macOS support.

## Core Capabilities (Win32 Backend)
- **Windows:** `NSWindow`, `NSWindowStyleMask` backed by `HWND` and `CreateWindowExW`
- **Application:** `NSApplication`, `NSApp`, `NSApplicationDelegate` backed by the Win32 message loop (`GetMessageW` / `DispatchMessageW`)
- **Views:** `NSView`, `NSResponder` handling window hierarchy and input
- **Events:** `NSEvent`, `NSEventType` backed by `WM_MOUSEMOVE`, `WM_LBUTTONDOWN`, `WM_KEYDOWN`
- **Color:** `NSColor`
