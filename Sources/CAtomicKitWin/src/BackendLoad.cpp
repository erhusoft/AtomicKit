// SPDX-License-Identifier: Apache-2.0
// Puts the backend of Win32 under the portable classes when the program loads, before main: the app calls nothing
// for it, the same as with AppKit.

// In AtomicKitWin32 (Win32Backend.swift).
extern "C" void atkwin_backend_loaded(void);

namespace {
struct BackendLoad {
    BackendLoad() { atkwin_backend_loaded(); }
};
BackendLoad backendLoad;
} // namespace
