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
    // `payloadId` is the id of a drag of this app (0 when it comes from another one), and `data` the IDataObject of
    // the drag, which can be read with atkwin_data_formats and atkwin_data_copy only during the call.
    // Over the window with a drag. Returns the effect that the target allows (DROPEFFECT_*).
    int32_t (*dragEnter)(void* hwnd, int32_t x, int32_t y, uint64_t payloadId, void* data);
    // Moving over the window. Returns the effect that the target allows.
    int32_t (*dragOver)(void* hwnd, int32_t x, int32_t y, uint64_t payloadId, void* data);
    // The drag left the window.
    void (*dragLeave)(void* hwnd);
    // Dropped on the window.
    void (*dropped)(void* hwnd, int32_t x, int32_t y, uint64_t payloadId, void* data);
} AtkDndCallbacks;

// Initializes OLE on the main thread (STA), once. Returns 0 on success or when it was already there.
int32_t atkwin_ole_init(void);

// Registers the window as a drop target of OLE.
int32_t atkwin_drop_register(void* hwnd, const AtkDndCallbacks* callbacks);

// Takes the registration away.
void atkwin_drop_unregister(void* hwnd);

// The clipboard formats that `data` (an IDataObject) has in memory (TYMED_HGLOBAL), up to `capacity` of them.
// Returns how many there are.
int32_t atkwin_data_formats(void* data, uint32_t* formats, int32_t capacity);

// A copy of what `data` has in `format`, which atkwin_free gives back, or null when it has none. `size` is its length.
uint8_t* atkwin_data_copy(void* data, uint32_t format, int64_t* size);

// Frees what atkwin_data_copy gave.
void atkwin_free(void* bytes);

// One format of what a drag carries: its clipboard format and its bytes.
typedef struct AtkDragFormat {
    uint32_t format;
    const uint8_t* bytes;
    int64_t size;
} AtkDragFormat;

// The IDataObject that a drag carries, as atkwin_drag_begin makes it. atkwin_release lets it go.
void* atkwin_drag_data(uint64_t payloadId, const AtkDragFormat* formats, int32_t count);

// Releases an object of COM.
void atkwin_release(void* object);

// Starts a drag of OLE that carries `payloadId` in the private format of the app, for its windows, and `formats` for
// the other apps, with the effects that it allows (DROPEFFECT_*). Runs its own loop of messages and returns the final
// effect, or 0 when it was cancelled.
int32_t atkwin_drag_begin(void* hwnd, uint64_t payloadId, const AtkDragFormat* formats, int32_t count, int32_t effects);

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

// ── Task Dialog ────────────────────────────────────────────────────────────
// Presents the task dialog of the system (comctl32 v6) and waits until the user answers it.

// Runs a task dialog owned by `hwndOwner` (may be null) that shows `heading` (the instruction), `detail` (the content,
// may be null), the box `verification` (may be null), the icon of `style` (0 warning, 1 informational, 2 critical) and
// the buttons `titles` with the answers `ids`. Returns the id of the button the user chose, or -1 when the system
// could not give the dialog. `verifiedOut` takes whether the box was checked when the dialog went away.
// Every string is UTF-16.
int32_t atkwin_task_dialog(void* hwndOwner, const uint16_t* heading, const uint16_t* detail, const uint16_t* verification,
                           int32_t style, const uint16_t* const* titles, const int32_t* ids, int32_t count,
                           int32_t* verifiedOut);

// ── Vertical blank ─────────────────────────────────────────────────────────
// Waits for the refreshes of the main screen, for the display links.

// The main output of DXGI, or null when there is none (a remote session). Close it with `atkwin_vblank_close`.
void* atkwin_vblank_open(void);
// Waits for the next vertical blank of `output`. Returns 0, or -1 when it cannot (the screens changed: open it again).
int32_t atkwin_vblank_wait(void* output);
void atkwin_vblank_close(void* output);

#ifdef __cplusplus
}
#endif

#endif // CATOMICKITWIN_H
