// SPDX-License-Identifier: Apache-2.0
// El provider de UI Automation de AtomicKit: sirve el árbol que Swift refresca con
// atkwin_uia_set_tree, convertido a IRawElementProviderSimple/Fragment/FragmentRoot.
#include "CAtomicKitWin.h"
#include <windows.h>
#include <ole2.h>
#include <objidl.h>
#include <uiautomationcore.h>
#include <uiautomationcoreapi.h>
#include <vector>
#include <string>
#include <unordered_map>

// Los ids de propiedades viven en UIAutomationClient.h, que no enlaza el shim.
enum UiaProperty : PROPERTYID {
    UiaPropertyRuntimeId = 30000,
    UiaPropertyBoundingRectangle = 30001,
    UiaPropertyProcessId = 30002,
    UiaPropertyControlType = 30003,
    UiaPropertyName = 30005,
    UiaPropertyIsControlElement = 30007,
    UiaPropertyIsContentElement = 30008,
    UiaPropertyFrameworkId = 30014,
    UiaPropertyIsEnabled = 30010,
    UiaPropertyIsKeyboardFocusable = 30019,
};

static BSTR utf8ToBstr(const std::string& utf8) {
    if (utf8.empty()) return SysAllocString(L"");
    int len = MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), nullptr, 0);
    if (len <= 0) return SysAllocString(L"");
    std::wstring wide(static_cast<size_t>(len), L'\0');
    MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), &wide[0], len);
    return SysAllocStringLen(wide.data(), static_cast<UINT>(len));
}

// Un nodo con el nombre vivo (las copias del árbol de Swift van con su texto).
struct UiaNode {
    int32_t id = 0, parent = -1;
    std::string name;
    int32_t controlType = 50033; // Pane
    int32_t x = 0, y = 0, w = 0, h = 0;
    bool isButton = false;
};

struct UiaState {
    CRITICAL_SECTION lock;
    std::unordered_map<HWND, std::vector<UiaNode>> trees;
    bool initialized = false;

    static UiaState& of() {
        static UiaState state;
        return state;
    }
    void ensureLock() {
        if (!initialized) {
            InitializeCriticalSection(&lock);
            initialized = true;
        }
    }
    const std::vector<UiaNode>* nodesOf(HWND window) const {
        auto it = trees.find(window);
        return it == trees.end() ? nullptr : &it->second;
    }
    UiaNode const* find(HWND window, int32_t id) const {
        auto* nodes = nodesOf(window);
        if (!nodes) return nullptr;
        for (auto const& node : *nodes) if (node.id == id) return &node;
        return nullptr;
    }
};

// ── El provider de un elemento ─────────────────────────────────────────────
class UiaElement : public IRawElementProviderSimple, public IRawElementProviderFragment,
                   public IRawElementProviderFragmentRoot {
    LONG refs = 1;
    HWND hwnd;
    int32_t id;
    bool isRoot;

    UiaNode snapshot() {
        auto& state = UiaState::of();
        state.ensureLock();
        EnterCriticalSection(&state.lock);
        UiaNode const* node = state.find(hwnd, id);
        UiaNode copy = node ? *node : UiaNode();
        if (node) copy.name = node->name;
        LeaveCriticalSection(&state.lock);
        return copy;
    }

public:
    UiaElement(HWND window, int32_t nodeId, bool root) : hwnd(window), id(nodeId), isRoot(root) {}

    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID riid, void** out) override {
        if (!out) return E_POINTER;
        *out = nullptr;
        if (riid == __uuidof(IUnknown)) { *out = static_cast<IUnknown*>(static_cast<IRawElementProviderSimple*>(this)); AddRef(); return S_OK; }
        if (riid == __uuidof(IRawElementProviderSimple)) { *out = static_cast<IRawElementProviderSimple*>(this); AddRef(); return S_OK; }
        if (riid == __uuidof(IRawElementProviderFragment)) { *out = static_cast<IRawElementProviderFragment*>(this); AddRef(); return S_OK; }
        if (isRoot && riid == __uuidof(IRawElementProviderFragmentRoot)) { *out = static_cast<IRawElementProviderFragmentRoot*>(this); AddRef(); return S_OK; }
        return E_NOINTERFACE;
    }
    ULONG STDMETHODCALLTYPE AddRef() override { return static_cast<ULONG>(InterlockedIncrement(&refs)); }
    ULONG STDMETHODCALLTYPE Release() override {
        ULONG left = static_cast<ULONG>(InterlockedDecrement(&refs));
        if (!left) delete this;
        return left;
    }

    // ── Simple ──
    HRESULT STDMETHODCALLTYPE get_ProviderOptions(enum ProviderOptions* options) override {
        if (!options) return E_POINTER;
        *options = ProviderOptions_ServerSideProvider;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE GetPatternProvider(PATTERNID pattern, IUnknown** out) override {
        if (!out) return E_POINTER;
        *out = nullptr;
        UiaNode node = snapshot();
        // Invoke sobre los botones: la invocación vuelve al hilo principal por un mensaje.
        if (pattern == 10000 /* UIA_InvokePatternId */ && node.isButton) {
            class InvokePattern : public IInvokeProvider {
                LONG refs = 1;
                HWND hwnd; int32_t id;
            public:
                InvokePattern(HWND window, int32_t nodeId) : hwnd(window), id(nodeId) {}
                HRESULT STDMETHODCALLTYPE QueryInterface(REFIID riid, void** out) override {
                    if (!out) return E_POINTER;
                    if (riid == __uuidof(IUnknown) || riid == __uuidof(IInvokeProvider)) { *out = static_cast<IInvokeProvider*>(this); AddRef(); return S_OK; }
                    *out = nullptr; return E_NOINTERFACE;
                }
                ULONG STDMETHODCALLTYPE AddRef() override { return static_cast<ULONG>(InterlockedIncrement(&refs)); }
                ULONG STDMETHODCALLTYPE Release() override {
                    ULONG left = static_cast<ULONG>(InterlockedDecrement(&refs));
                    if (!left) delete this;
                    return left;
                }
                HRESULT STDMETHODCALLTYPE Invoke() override {
                    PostMessage(hwnd, ATKWIN_UIA_INVOKE, static_cast<WPARAM>(id), 0);
                    return S_OK;
                }
            };
            *out = new InvokePattern(hwnd, id);
            return S_OK;
        }
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE GetPropertyValue(PROPERTYID property, VARIANT* out) override {
        if (!out) return E_POINTER;
        VariantInit(out);
        UiaNode node = snapshot();
        switch (property) {
        case UiaPropertyName:
            out->vt = VT_BSTR;
            out->bstrVal = utf8ToBstr(node.name);
            return S_OK;
        case UiaPropertyControlType:
            out->vt = VT_I4; out->lVal = node.controlType; return S_OK;
        case UiaPropertyIsControlElement:
        case UiaPropertyIsContentElement:
        case UiaPropertyIsEnabled:
            out->vt = VT_BOOL; out->boolVal = VARIANT_TRUE; return S_OK;
        case UiaPropertyIsKeyboardFocusable:
            out->vt = VT_BOOL; out->boolVal = node.isButton ? VARIANT_TRUE : VARIANT_FALSE; return S_OK;
        case UiaPropertyProcessId:
            out->vt = VT_I4; out->lVal = static_cast<LONG>(GetCurrentProcessId()); return S_OK;
        case UiaPropertyFrameworkId:
            out->vt = VT_BSTR; out->bstrVal = SysAllocString(L"AtomicUI"); return S_OK;
        default:
            return S_OK;
        }
    }
    HRESULT STDMETHODCALLTYPE get_HostRawElementProvider(IRawElementProviderSimple** out) override {
        if (!out) return E_POINTER;
        if (isRoot) return UiaHostProviderFromHwnd(hwnd, out);
        *out = nullptr;
        return S_OK;
    }
    // ── Fragment ──
    HRESULT STDMETHODCALLTYPE GetRuntimeId(SAFEARRAY** out) override {
        if (!out) return E_POINTER;
        if (isRoot) {
            *out = nullptr;
            return S_OK;
        }
        // El id de runtime empieza por UiaAppendRuntimeId (3) y sigue el id estable del nodo.
        SAFEARRAY* array = SafeArrayCreateVector(VT_I4, 0, 2);
        if (!array) return E_OUTOFMEMORY;
        LONG values[2] = { UiaAppendRuntimeId, id };
        LONG idx = 0;
        SafeArrayPutElement(array, &idx, &values[0]);
        idx = 1;
        SafeArrayPutElement(array, &idx, &values[1]);
        *out = array;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE get_BoundingRectangle(UiaRect* rect) override {
        if (!rect) return E_POINTER;
        UiaNode node = snapshot();
        // De las coordenadas del cliente a las de la pantalla.
        POINT topLeft = { node.x, node.y };
        ClientToScreen(hwnd, &topLeft);
        rect->left = static_cast<double>(topLeft.x);
        rect->top = static_cast<double>(topLeft.y);
        rect->width = static_cast<double>(node.w);
        rect->height = static_cast<double>(node.h);
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE GetEmbeddedFragmentRoots(SAFEARRAY** out) override {
        if (out) *out = nullptr;
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE SetFocus() override { return S_OK; }
    HRESULT STDMETHODCALLTYPE get_FragmentRoot(IRawElementProviderFragmentRoot** out) override {
        if (!out) return E_POINTER;
        *out = new UiaElement(hwnd, 0, true);
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE Navigate(NavigateDirection direction, IRawElementProviderFragment** out) override {
        if (!out) return E_POINTER;
        *out = nullptr;
        auto& state = UiaState::of();
        state.ensureLock();
        EnterCriticalSection(&state.lock);
        auto* nodes = state.nodesOf(hwnd);
        UiaNode const* me = state.find(hwnd, id);
        int32_t target = -1;
        if (nodes && me) {
            switch (direction) {
            case NavigateDirection_Parent: target = me->parent; break;
            case NavigateDirection_FirstChild: {
                for (auto const& node : *nodes) if (node.parent == id) { target = node.id; break; }
                break;
            }
            case NavigateDirection_LastChild: {
                for (auto it = nodes->rbegin(); it != nodes->rend(); ++it)
                    if (it->parent == id) { target = it->id; break; }
                break;
            }
            case NavigateDirection_NextSibling: case NavigateDirection_PreviousSibling: {
                for (size_t i = 0; i < nodes->size(); ++i) {
                    if ((*nodes)[i].id != id) continue;
                    if (direction == NavigateDirection_NextSibling) {
                        for (size_t j = i + 1; j < nodes->size(); ++j) {
                            if ((*nodes)[j].parent == me->parent) { target = (*nodes)[j].id; break; }
                        }
                    } else {
                        for (size_t j = i; j > 0; --j) {
                            if ((*nodes)[j - 1].parent == me->parent) { target = (*nodes)[j - 1].id; break; }
                        }
                    }
                    break;
                }
                break;
            }
            }
        }
        LeaveCriticalSection(&state.lock);
        if (target >= 0 && !(target == 0 && direction == NavigateDirection_Parent && isRoot))
            *out = new UiaElement(hwnd, target, target == 0);
        return S_OK;
    }

    // ── FragmentRoot ──
    HRESULT STDMETHODCALLTYPE ElementProviderFromPoint(double, double, IRawElementProviderFragment** out) override {
        if (!out) return E_POINTER;
        *out = new UiaElement(hwnd, 0, true);
        return S_OK;
    }
    HRESULT STDMETHODCALLTYPE GetFocus(IRawElementProviderFragment** out) override {
        if (!out) return E_POINTER;
        *out = new UiaElement(hwnd, 0, true);
        return S_OK;
    }
};

void atkwin_uia_attach(void* hwnd) {
    auto& state = UiaState::of();
    state.ensureLock();
    EnterCriticalSection(&state.lock);
    state.trees[static_cast<HWND>(hwnd)];
    LeaveCriticalSection(&state.lock);
}

void atkwin_uia_set_tree(void* hwnd, const AtkUiaNode* nodes, int32_t count) {
    auto& state = UiaState::of();
    state.ensureLock();
    EnterCriticalSection(&state.lock);
    auto& list = state.trees[static_cast<HWND>(hwnd)];
    list.clear();
    list.reserve(static_cast<size_t>(count));
    for (int32_t i = 0; i < count; ++i) {
        UiaNode node;
        node.id = nodes[i].id;
        node.parent = nodes[i].parent;
        node.name = nodes[i].name ? nodes[i].name : "";
        node.controlType = nodes[i].controlType;
        node.x = nodes[i].x; node.y = nodes[i].y;
        node.w = nodes[i].w; node.h = nodes[i].h;
        node.isButton = nodes[i].isButton != 0;
        list.push_back(std::move(node));
    }
    LeaveCriticalSection(&state.lock);
}

void atkwin_uia_detach(void* hwnd) {
    auto& state = UiaState::of();
    if (!state.initialized) return;
    EnterCriticalSection(&state.lock);
    state.trees.erase(static_cast<HWND>(hwnd));
    LeaveCriticalSection(&state.lock);
}

int64_t atkwin_uia_getobject(void* hwnd, int64_t wparam, int64_t lparam) {
    atkwin_ole_init();
    if (static_cast<long>(lparam) != static_cast<long>(UiaRootObjectId)) return 0;
    auto& state = UiaState::of();
    if (!state.initialized) return 0;
    HWND window = static_cast<HWND>(hwnd);
    EnterCriticalSection(&state.lock);
    bool present = state.trees.find(window) != state.trees.end();
    LeaveCriticalSection(&state.lock);
    if (!present) return 0;
    auto root = new UiaElement(window, 0, true);
    LRESULT result = UiaReturnRawElementProvider(window, static_cast<WPARAM>(wparam), static_cast<LPARAM>(lparam), root);
    root->Release();
    return static_cast<int64_t>(result);
}
