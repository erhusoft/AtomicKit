// SPDX-License-Identifier: Apache-2.0
// The COM of OLE Drag & Drop for AtomicKit: an IDropTarget per window, and an IDataObject with an IDropSource for
// what this app drags. Swift reaches all of it through the flat functions of CAtomicKitWin.h.
#include "CAtomicKitWin.h"
#include <windows.h>
#include <ole2.h>
#include <objidl.h>
#include <shlwapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static AtkDndCallbacks g_callbacks = {};
static bool g_oleInitialized = false;

int32_t atkwin_ole_init(void) {
    if (g_oleInitialized) return S_OK;
    // STA: OLE Drag & Drop y UIA lo exigen en el hilo de la ventana.
    HRESULT hr = OleInitialize(nullptr);
    if (FAILED(hr) && hr != RPC_E_CHANGED_MODE && hr != S_FALSE) return static_cast<int32_t>(hr);
    g_oleInitialized = true;
    return S_OK;
}

// ── El formato privado que lleva el id del payload de esta app ─────────────
static UINT g_privateFormat = 0;
static UINT privateFormat() {
    if (!g_privateFormat) g_privateFormat = RegisterClipboardFormatW(L"com.atomicui.drag");
    return g_privateFormat;
}

// ── IDataObject: texto plano (CF_UNICODETEXT) + el id del payload (formato privado) ─────────────
class DataObject : public IDataObject {
    LONG refs = 1;
    HGLOBAL textGlobal = nullptr;   // CF_UNICODETEXT con el texto que se arrastra.
    HGLOBAL idGlobal = nullptr;     // Formato privado con el id del payload (uint64).
    ULONG refsCount() { return refs; }

public:
    DataObject(uint64_t payloadId, const char* text) {
        if (text) {
            int wchars = MultiByteToWideChar(CP_UTF8, 0, text, -1, nullptr, 0);
            if (wchars > 0) {
                textGlobal = GlobalAlloc(GMEM_MOVEABLE, static_cast<SIZE_T>(wchars) * sizeof(WCHAR));
                if (textGlobal) {
                    auto dst = static_cast<WCHAR*>(GlobalLock(textGlobal));
                    if (dst) {
                        MultiByteToWideChar(CP_UTF8, 0, text, -1, dst, wchars);
                        GlobalUnlock(textGlobal);
                    }
                }
            }
        }
        idGlobal = GlobalAlloc(GMEM_MOVEABLE, sizeof(uint64_t));
        if (idGlobal) {
            auto dst = static_cast<uint64_t*>(GlobalLock(idGlobal));
            if (dst) {
                *dst = payloadId;
                GlobalUnlock(idGlobal);
            }
        }
    }

    virtual ~DataObject() {
        if (textGlobal) GlobalFree(textGlobal);
        if (idGlobal) GlobalFree(idGlobal);
    }

    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID riid, void** out) override {
        if (!out) return E_POINTER;
        if (riid == IID_IUnknown || riid == IID_IDataObject) { *out = static_cast<IDataObject*>(this); AddRef(); return S_OK; }
        *out = nullptr; return E_NOINTERFACE;
    }
    ULONG STDMETHODCALLTYPE AddRef() override { return static_cast<ULONG>(InterlockedIncrement(&refs)); }
    ULONG STDMETHODCALLTYPE Release() override { ULONG left = static_cast<ULONG>(InterlockedDecrement(&refs)); if (!left) delete this; return left; }

    HRESULT STDMETHODCALLTYPE GetData(FORMATETC* format, STGMEDIUM* medium) override {
        if (!format || !medium) return E_POINTER;
        medium->pUnkForRelease = nullptr;
        if (format->cfFormat == CF_UNICODETEXT && (format->tymed & TYMED_HGLOBAL) && textGlobal) {
            medium->tymed = TYMED_HGLOBAL;
            medium->hGlobal = GlobalDup(textGlobal);
            return medium->hGlobal ? S_OK : STG_E_MEDIUMFULL;
        }
        if (format->cfFormat == privateFormat() && (format->tymed & TYMED_HGLOBAL) && idGlobal) {
            medium->tymed = TYMED_HGLOBAL;
            medium->hGlobal = GlobalDup(idGlobal);
            return medium->hGlobal ? S_OK : STG_E_MEDIUMFULL;
        }
        return DV_E_FORMATETC;
    }
    HRESULT STDMETHODCALLTYPE GetDataHere(FORMATETC*, STGMEDIUM*) override { return E_NOTIMPL; }
    HRESULT STDMETHODCALLTYPE QueryGetData(FORMATETC* format) override {
        if (!format) return E_POINTER;
        if (format->cfFormat == CF_UNICODETEXT && textGlobal) return S_OK;
        if (format->cfFormat == privateFormat() && idGlobal) return S_OK;
        return DV_E_FORMATETC;
    }
    HRESULT STDMETHODCALLTYPE GetCanonicalFormatEtc(FORMATETC* in, FORMATETC* out) override {
        if (!out) return E_POINTER;
        *out = *in; out->ptd = nullptr; return DATA_S_SAMEFORMATETC;
    }
    HRESULT STDMETHODCALLTYPE SetData(FORMATETC*, STGMEDIUM*, BOOL) override { return E_NOTIMPL; }
    HRESULT STDMETHODCALLTYPE EnumFormatEtc(DWORD, IEnumFORMATETC**) override { return E_NOTIMPL; }
    HRESULT STDMETHODCALLTYPE DAdvise(FORMATETC*, DWORD, IAdviseSink*, DWORD*) override { return OLE_E_ADVISENOTSUPPORTED; }
    HRESULT STDMETHODCALLTYPE DUnadvise(DWORD) override { return OLE_E_ADVISENOTSUPPORTED; }
    HRESULT STDMETHODCALLTYPE EnumDAdvise(IEnumSTATDATA**) override { return OLE_E_ADVISENOTSUPPORTED; }

private:
    static HGLOBAL GlobalDup(HGLOBAL source) {
        SIZE_T size = GlobalSize(source);
        HGLOBAL copy = GlobalAlloc(GMEM_MOVEABLE, size);
        if (!copy) return nullptr;
        auto src = GlobalLock(source);
        auto dst = GlobalLock(copy);
        if (src && dst) memcpy(dst, src, size);
        if (src) GlobalUnlock(source);
        if (dst) GlobalUnlock(copy);
        return copy;
    }
};

// ── IDropSource ─────────────────────────────────────────────────────────────
class DropSource : public IDropSource {
    LONG refs = 1;
public:
    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID riid, void** out) override {
        if (!out) return E_POINTER;
        if (riid == IID_IUnknown || riid == IID_IDropSource) { *out = static_cast<IDropSource*>(this); AddRef(); return S_OK; }
        *out = nullptr; return E_NOINTERFACE;
    }
    ULONG STDMETHODCALLTYPE AddRef() override { return static_cast<ULONG>(InterlockedIncrement(&refs)); }
    ULONG STDMETHODCALLTYPE Release() override { ULONG left = static_cast<ULONG>(InterlockedDecrement(&refs)); if (!left) delete this; return left; }
    HRESULT STDMETHODCALLTYPE QueryContinueDrag(BOOL escape, DWORD keys) override {
        if (escape) return DRAGDROP_S_CANCEL;
        if (!(keys & (MK_LBUTTON | MK_RBUTTON))) return DRAGDROP_S_DROP;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE GiveFeedback(DWORD) override { return DRAGDROP_S_USEDEFAULTCURSORS; }
};

// ── IDropTarget por ventana ─────────────────────────────────────────────────
class DropTarget : public IDropTarget {
    LONG refs = 1;
    HWND hwnd = nullptr;
    // What is dragged over the window, kept from DragEnter to DragLeave or Drop, as DragOver does not bring it.
    IDataObject* current = nullptr;
    uint64_t currentId = 0;
public:
    explicit DropTarget(HWND window) : hwnd(window) {}
    virtual ~DropTarget() { forget(); }

    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID riid, void** out) override {
        if (!out) return E_POINTER;
        if (riid == IID_IUnknown || riid == IID_IDropTarget) { *out = static_cast<IDropTarget*>(this); AddRef(); return S_OK; }
        *out = nullptr; return E_NOINTERFACE;
    }
    ULONG STDMETHODCALLTYPE AddRef() override { return static_cast<ULONG>(InterlockedIncrement(&refs)); }
    ULONG STDMETHODCALLTYPE Release() override { ULONG left = static_cast<ULONG>(InterlockedDecrement(&refs)); if (!left) delete this; return left; }

    HRESULT STDMETHODCALLTYPE DragEnter(IDataObject* data, DWORD, POINTL, DWORD* effect) override {
        forget();
        if (!g_callbacks.dragEnter || !data) { if (effect) *effect = DROPEFFECT_NONE; return S_OK; }
        current = data;
        current->AddRef();
        currentId = payloadId(data);
        POINT pt = cursorNow();
        int32_t allowed = g_callbacks.dragEnter(hwnd, pt.x, pt.y, currentId, current);
        if (effect) *effect = allowed ? DROPEFFECT_COPY : DROPEFFECT_NONE;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE DragOver(DWORD, POINTL, DWORD* effect) override {
        if (!g_callbacks.dragOver || !current) { if (effect) *effect = DROPEFFECT_NONE; return S_OK; }
        POINT pt = cursorNow();
        int32_t allowed = g_callbacks.dragOver(hwnd, pt.x, pt.y, currentId, current);
        if (effect) *effect = allowed ? DROPEFFECT_COPY : DROPEFFECT_NONE;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE DragLeave() override {
        forget();
        if (g_callbacks.dragLeave) g_callbacks.dragLeave(hwnd);
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE Drop(IDataObject* data, DWORD, POINTL, DWORD* effect) override {
        forget();
        if (!g_callbacks.dropped || !data) { if (effect) *effect = DROPEFFECT_NONE; return S_OK; }
        POINT pt = cursorNow();
        g_callbacks.dropped(hwnd, pt.x, pt.y, payloadId(data), data);
        if (effect) *effect = DROPEFFECT_COPY;
        return S_OK;
    }

private:
    void forget() {
        if (current) current->Release();
        current = nullptr;
        currentId = 0;
    }
    static POINT cursorNow() { POINT pt; GetCursorPos(&pt); return pt; }
    static uint64_t payloadId(IDataObject* data) {
        uint64_t id = 0;
        FORMATETC query = { static_cast<CLIPFORMAT>(privateFormat()), nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL };
        STGMEDIUM medium = {};
        if (SUCCEEDED(data->GetData(&query, &medium))) {
            if (medium.tymed == TYMED_HGLOBAL && medium.hGlobal && GlobalSize(medium.hGlobal) >= sizeof(uint64_t)) {
                auto src = static_cast<uint64_t*>(GlobalLock(medium.hGlobal));
                if (src) { id = *src; GlobalUnlock(medium.hGlobal); }
            }
            ReleaseStgMedium(&medium);
        }
        return id;
    }
};

int32_t atkwin_data_formats(void* data, uint32_t* formats, int32_t capacity) {
    auto object = static_cast<IDataObject*>(data);
    if (!object) return 0;
    IEnumFORMATETC* list = nullptr;
    if (FAILED(object->EnumFormatEtc(DATADIR_GET, &list)) || !list) return 0;
    int32_t count = 0;
    FORMATETC format = {};
    while (list->Next(1, &format, nullptr) == S_OK) {
        if (format.ptd) CoTaskMemFree(format.ptd);
        if (!(format.tymed & TYMED_HGLOBAL) || format.dwAspect != DVASPECT_CONTENT) continue;
        bool seen = false;
        for (int32_t i = 0; i < count && i < capacity; i++) seen = seen || formats[i] == format.cfFormat;
        if (seen) continue;
        if (count < capacity && formats) formats[count] = format.cfFormat;
        count++;
    }
    list->Release();
    return count;
}

uint8_t* atkwin_data_copy(void* data, uint32_t format, int64_t* size) {
    if (size) *size = 0;
    auto object = static_cast<IDataObject*>(data);
    if (!object) return nullptr;
    FORMATETC query = { static_cast<CLIPFORMAT>(format), nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL };
    STGMEDIUM medium = {};
    if (FAILED(object->GetData(&query, &medium))) return nullptr;
    uint8_t* copy = nullptr;
    if (medium.tymed == TYMED_HGLOBAL && medium.hGlobal) {
        SIZE_T length = GlobalSize(medium.hGlobal);
        auto src = GlobalLock(medium.hGlobal);
        if (src) {
            copy = static_cast<uint8_t*>(malloc(length ? length : 1));
            if (copy) {
                memcpy(copy, src, length);
                if (size) *size = static_cast<int64_t>(length);
            }
            GlobalUnlock(medium.hGlobal);
        }
    }
    ReleaseStgMedium(&medium);
    return copy;
}

void atkwin_free(void* bytes) { free(bytes); }

int32_t atkwin_drop_register(void* hwnd, const AtkDndCallbacks* callbacks) {
    atkwin_ole_init();
    if (callbacks) g_callbacks = *callbacks;
    auto target = new DropTarget(static_cast<HWND>(hwnd));
    HRESULT hr = RegisterDragDrop(static_cast<HWND>(hwnd), target);
    target->Release();
    return static_cast<int32_t>(hr);
}

void atkwin_drop_unregister(void* hwnd) {
    RevokeDragDrop(static_cast<HWND>(hwnd));
}

int32_t atkwin_drag_begin(void* hwnd, uint64_t payloadId, const char* text) {
    atkwin_ole_init();
    ReleaseCapture();
    auto data = new DataObject(payloadId, text);
    auto source = new DropSource();
    DWORD effect = DROPEFFECT_NONE;
    HRESULT hr = DoDragDrop(data, source, DROPEFFECT_COPY | DROPEFFECT_MOVE, &effect);
    data->Release();
    source->Release();
    if (hr == DRAGDROP_S_DROP) return static_cast<int32_t>(effect);
    if (hr == DRAGDROP_S_CANCEL) return 0;
    return static_cast<int32_t>(hr);
}
