# AppKit (Win32 Backend)

This package provides the Apple-compatible `AppKit` API on Windows backed by **Win32**.

## Core Capabilities
- Windows: `NSWindow`, `NSWindowStyleMask` backed by `HWND` and `CreateWindowExW`
- Application: `NSApplication`, `NSApp`, `NSApplicationDelegate` backed by the Win32 message loop (`GetMessageW` / `DispatchMessageW`)
- Views: `NSView`, `NSResponder` handling window hierarchy and input
- Events: `NSEvent`, `NSEventType` backed by `WM_MOUSEMOVE`, `WM_LBUTTONDOWN`, `WM_KEYDOWN`
- Color: `NSColor`
