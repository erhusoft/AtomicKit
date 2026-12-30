// SPDX-License-Identifier: Apache-2.0
// The task dialog of the system for AtomicKit's NSAlert: comctl32 v6 carries the instruction, the content, the
// buttons with their titles, and the box that asks whether to show the dialog again. The manifest of comctl32 v6
// does not come with the executable, so this puts an activation context of its own for the time of the dialog.
#include "CAtomicKitWin.h"
#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#include <windows.h>
#include <commctrl.h>
#include <shellapi.h>
#include <stdio.h>
#include <vector>

// ── El contexto de activación de comctl32 v6 ───────────────────────────────
// TaskDialogIndirect pide la versión 6 de comctl32, que el sistema da a quien lleva su manifiesto. El manifiesto no
// va con el ejecutable: se toma el de shell32 (su recurso 124, que pide la versión 6), sin escribir nada en el disco.
static HANDLE g_actCtx = INVALID_HANDLE_VALUE;

static HANDLE activationContext() {
    if (g_actCtx != INVALID_HANDLE_VALUE) return g_actCtx;
    HMODULE shell = GetModuleHandleW(L"shell32.dll");
    if (!shell) return INVALID_HANDLE_VALUE;
    ACTCTXW context = {};
    context.cbSize = sizeof(context);
    context.hModule = shell;
    context.lpResourceName = MAKEINTRESOURCEW(124);
    context.dwFlags = ACTCTX_FLAG_HMODULE_VALID | ACTCTX_FLAG_RESOURCE_NAME_VALID;
    g_actCtx = CreateActCtxW(&context);
    return g_actCtx;
}

int32_t atkwin_task_dialog(void* hwndOwner, const uint16_t* heading, const uint16_t* detail, const uint16_t* verification,
                           int32_t style, const uint16_t* const* titles, const int32_t* ids, int32_t count,
                           int32_t* verifiedOut) {
    if (count <= 0 || !titles || !ids) return -1;
    HANDLE context = activationContext();
    ULONG_PTR cookie = 0;
    bool activated = context != INVALID_HANDLE_VALUE && ActivateActCtx(context, &cookie);

    // TaskDialogIndirect solo existe en la versión 6 de comctl32, la que da el contexto de activación. No se enlaza
    // con ella: el import estático iría contra la versión 5 que carga el sistema sin el contexto, y el ejecutable no
    // arrancaría. Se busca dentro del contexto ya activado.
    typedef HRESULT (WINAPI *TaskDialogIndirectFn)(const TASKDIALOGCONFIG*, int*, int*, BOOL*);
    HMODULE comctl = activated ? LoadLibraryW(L"comctl32.dll") : nullptr;
    TaskDialogIndirectFn taskDialogIndirect =
        comctl ? reinterpret_cast<TaskDialogIndirectFn>(GetProcAddress(comctl, "TaskDialogIndirect")) : nullptr;
    if (!taskDialogIndirect) {
        if (activated) DeactivateActCtx(0, cookie);
        return -1;
    }

    TASKDIALOGCONFIG config = {};
    config.cbSize = sizeof(config);
    config.hwndParent = static_cast<HWND>(hwndOwner);
    config.dwFlags = TDF_POSITION_RELATIVE_TO_WINDOW | TDF_SIZE_TO_CONTENT | TDF_USE_HICON_MAIN;
    if (verification) config.pszVerificationText = reinterpret_cast<LPCWSTR>(verification);
    config.pszMainInstruction = reinterpret_cast<LPCWSTR>(heading);
    if (detail && *detail) config.pszContent = reinterpret_cast<LPCWSTR>(detail);
    config.dwCommonButtons = 0;
    // El primer botón es el que responde a Enter, como el primero de una alerta en el Mac.
    config.nDefaultButton = ids[0];
    // La gravedad da el icono: error, información o advertencia.
    const wchar_t* icon = style == 2 ? IDI_ERROR : (style == 1 ? IDI_INFORMATION : IDI_WARNING);
    config.hMainIcon = LoadIconW(nullptr, icon);

    std::vector<TASKDIALOG_BUTTON> buttons(count);
    for (int32_t index = 0; index < count; ++index) {
        buttons[index].nButtonID = ids[index];
        buttons[index].pszButtonText = reinterpret_cast<LPCWSTR>(titles[index]);
    }
    config.cButtons = static_cast<UINT>(count);
    config.pButtons = buttons.data();

    int32_t chosen = 0;
    BOOL checked = FALSE;
    HRESULT result = taskDialogIndirect(&config, &chosen, nullptr, verification ? &checked : nullptr);
    if (activated) DeactivateActCtx(0, cookie);
    if (FAILED(result)) return -1;
    if (verifiedOut) *verifiedOut = checked ? 1 : 0;
    return chosen;
}
