// SPDX-License-Identifier: Apache-2.0
#ifndef CATOMICKITWIN_H
#define CATOMICKITWIN_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// ── OLE Drag & Drop ────────────────────────────────────────────────────────
// The callbacks are called on the main thread, from the loop of DoDragDrop.

typedef struct AtkDndCallbacks {
    // Over the window with a drag. Returns the effect that the target allows (DROPEFFECT_*).
    int32_t (*dragEnter)(void* hwnd, int32_t x, int32_t y, uint64_t payloadId, const char* text);
    // Moving over the window. Returns the effect that the target allows.
    int32_t (*dragOver)(void* hwnd, int32_t x, int32_t y, uint64_t payloadId, const char* text);
    // The drag left the window.
    void (*dragLeave)(void* hwnd);
    // Dropped on the window. `payloadId` is the id of the drag of this app (0 when it comes from another one), and
    // `text` is the text that carries (null when it carries none).
    void (*dropped)(void* hwnd, int32_t x, int32_t y, uint64_t payloadId, const char* text);
} AtkDndCallbacks;

// Initializes OLE on the main thread (STA), once. Returns 0 on success or when it was already there.
int32_t atkwin_ole_init(void);

// Registers the window as a drop target of OLE.
int32_t atkwin_drop_register(void* hwnd, const AtkDndCallbacks* callbacks);

// Takes the registration away.
void atkwin_drop_unregister(void* hwnd);

// Starts a drag of OLE that carries `payloadId` in the private format of the app and `text` (UTF-8, may be null) as
// plain text. Runs its own loop of messages and returns the final effect (DROPEFFECT_*), or 0 when it was cancelled.
int32_t atkwin_drag_begin(void* hwnd, uint64_t payloadId, const char* text);

// ── UI Automation ──────────────────────────────────────────────────────────
// The tree is a flat array of nodes that Swift refreshes; UIA reads it from its own threads, which the shim serves
// without calling Swift back. Invoking a button posts a message to the window.

typedef struct AtkUiaNode {
    int32_t id;          // The place of the node in the array.
    int32_t parent;      // The id of the parent, or -1 for the root.
    const char* name;    // UTF-8, may be "".
    int32_t controlType; // UIA_ControlTypeId.
    int32_t x, y, w, h;  // The rect in the coordinates of the client of the window.
    int32_t isButton;    // Whether it answers to Invoke.
} AtkUiaNode;

// Answers WM_GETOBJECT for `hwnd`: returns what the WndProc has to return.
int64_t atkwin_uia_getobject(void* hwnd, int64_t wparam, int64_t lparam);

// Prepares the provider of the window (once, before the tree goes in).
void atkwin_uia_attach(void* hwnd);

// Puts the tree of the window up to date (a copy is kept for the threads of UIA).
void atkwin_uia_set_tree(void* hwnd, const AtkUiaNode* nodes, int32_t count);

// Takes the provider of the window away.
void atkwin_uia_detach(void* hwnd);

// The message the window receives when UIA invokes a button (`wParam` is the id of the node).
// WM_APP is 0x8000.
#ifdef __cplusplus
constexpr uint32_t ATKWIN_UIA_INVOKE = 0x8000 + 0x1A1;
#else
#define ATKWIN_UIA_INVOKE (0x8000 + 0x1A1)
#endif

#ifdef __cplusplus
}
#endif

#endif // CATOMICKITWIN_H
