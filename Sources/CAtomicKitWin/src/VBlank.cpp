// SPDX-License-Identifier: Apache-2.0
// The wait for the refresh of the screen, for AtomicKit's display links: the vertical blank of the main output of
// DXGI. DwmFlush would also wait for it, but only when the desktop composes a frame, and a still screen composes none.
#include "CAtomicKitWin.h"
#include <windows.h>
#include <dxgi.h>

void* atkwin_vblank_open(void) {
    IDXGIFactory1* factory = nullptr;
    if (FAILED(CreateDXGIFactory1(__uuidof(IDXGIFactory1), reinterpret_cast<void**>(&factory)))) return nullptr;
    IDXGIOutput* output = nullptr;
    IDXGIAdapter1* adapter = nullptr;
    // The first output of the first adapter that has one is the main screen.
    for (UINT index = 0; !output && factory->EnumAdapters1(index, &adapter) == S_OK; ++index) {
        adapter->EnumOutputs(0, &output);
        adapter->Release();
    }
    factory->Release();
    return output;
}

int32_t atkwin_vblank_wait(void* output) {
    if (!output) return -1;
    return SUCCEEDED(static_cast<IDXGIOutput*>(output)->WaitForVBlank()) ? 0 : -1;
}

void atkwin_vblank_close(void* output) {
    if (output) static_cast<IDXGIOutput*>(output)->Release();
}
