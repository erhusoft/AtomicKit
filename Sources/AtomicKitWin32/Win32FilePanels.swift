// SPDX-License-Identifier: Apache-2.0
import Foundation
import WinSDK
import AtomicKitPortable

/// Runs `NSSavePanel` and `NSOpenPanel` with the common file dialogs of the system.
@MainActor
final class Win32FilePanelPresenter: NSFilePanelPresenter {
    func run(_ panel: NSSavePanel, owner: NSWindow?) -> NSApplication.ModalResponse {
        if let open = panel as? NSOpenPanel { return runOpen(open, owner: owner?.hwnd) }
        return runSave(panel, owner: owner?.hwnd)
    }

    private func runSave(_ panel: NSSavePanel, owner: HWND?) -> NSApplication.ModalResponse {
        var buffer = Array<WCHAR>(repeating: 0, count: 4096)
        for (i, unit) in panel.nameFieldStringValue.utf16.prefix(buffer.count - 1).enumerated() { buffer[i] = unit }
        let filter = Array("All Files\0*.*\0\0".utf16)
        let initDir = panel.directoryURL.map { Array($0.path.utf16) + [0] }
        let effectiveTitle = panel.title.isEmpty ? (panel.prompt ?? "") : panel.title
        let titleBuf = effectiveTitle.isEmpty ? nil : Array(effectiveTitle.utf16) + [0]
        let ok: Bool = buffer.withUnsafeMutableBufferPointer { bufPtr in
            filter.withUnsafeBufferPointer { filterPtr in
                var ofn = OPENFILENAMEW()
                ofn.lStructSize = DWORD(MemoryLayout<OPENFILENAMEW>.size)
                ofn.hwndOwner = owner
                ofn.lpstrFilter = filterPtr.baseAddress
                ofn.lpstrFile = bufPtr.baseAddress
                ofn.nMaxFile = DWORD(bufPtr.count)
                var flags = DWORD(OFN_EXPLORER | OFN_OVERWRITEPROMPT | OFN_NOCHANGEDIR)
                if !panel.canCreateDirectories { flags |= DWORD(OFN_PATHMUSTEXIST) }
                ofn.Flags = flags
                if let initDir {
                    return initDir.withUnsafeBufferPointer { dirPtr in
                        ofn.lpstrInitialDir = dirPtr.baseAddress
                        if let titleBuf {
                            return titleBuf.withUnsafeBufferPointer { tPtr in
                                ofn.lpstrTitle = tPtr.baseAddress
                                return GetSaveFileNameW(&ofn)
                            }
                        }
                        return GetSaveFileNameW(&ofn)
                    }
                }
                if let titleBuf {
                    return titleBuf.withUnsafeBufferPointer { tPtr in
                        ofn.lpstrTitle = tPtr.baseAddress
                        return GetSaveFileNameW(&ofn)
                    }
                }
                return GetSaveFileNameW(&ofn)
            }
        }
        guard ok else { return .cancel }
        let end = buffer.firstIndex(of: 0) ?? buffer.count
        let path = String(decoding: buffer[..<end], as: UTF16.self)
        guard !path.isEmpty else { return .cancel }
        panel.url = URL(fileURLWithPath: path)
        return .OK
    }

    private func runOpen(_ panel: NSOpenPanel, owner: HWND?) -> NSApplication.ModalResponse {
        var buffer = Array<WCHAR>(repeating: 0, count: 32_768)
        let filter = Array("All Files\0*.*\0\0".utf16)
        let initDir = panel.directoryURL.map { Array($0.path.utf16) + [0] }
        let titleBuf = panel.title.isEmpty ? nil : Array(panel.title.utf16) + [0]
        var flags = DWORD(OFN_EXPLORER | OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_NOCHANGEDIR)
        if panel.allowsMultipleSelection { flags |= DWORD(OFN_ALLOWMULTISELECT) }
        let ok: Bool = buffer.withUnsafeMutableBufferPointer { bufPtr in
            filter.withUnsafeBufferPointer { filterPtr in
                var ofn = OPENFILENAMEW()
                ofn.lStructSize = DWORD(MemoryLayout<OPENFILENAMEW>.size)
                ofn.hwndOwner = owner
                ofn.lpstrFilter = filterPtr.baseAddress
                ofn.lpstrFile = bufPtr.baseAddress
                ofn.nMaxFile = DWORD(bufPtr.count)
                ofn.Flags = flags
                if let initDir {
                    return initDir.withUnsafeBufferPointer { dirPtr in
                        ofn.lpstrInitialDir = dirPtr.baseAddress
                        if let titleBuf {
                            return titleBuf.withUnsafeBufferPointer { tPtr in
                                ofn.lpstrTitle = tPtr.baseAddress
                                return GetOpenFileNameW(&ofn)
                            }
                        }
                        return GetOpenFileNameW(&ofn)
                    }
                }
                if let titleBuf {
                    return titleBuf.withUnsafeBufferPointer { tPtr in
                        ofn.lpstrTitle = tPtr.baseAddress
                        return GetOpenFileNameW(&ofn)
                    }
                }
                return GetOpenFileNameW(&ofn)
            }
        }
        guard ok else { return .cancel }
        // Parse null-separated list: either single path, or directory\0file1\0file2\0\0
        var parts: [String] = []
        var start = 0
        while start < buffer.count, buffer[start] != 0 {
            let end = buffer[start...].firstIndex(of: 0) ?? buffer.count
            parts.append(String(decoding: buffer[start..<end], as: UTF16.self))
            start = end + 1
        }
        guard !parts.isEmpty else { return .cancel }
        if parts.count == 1 {
            let chosen = URL(fileURLWithPath: parts[0])
            panel.url = chosen
            panel.urls = [chosen]
        } else {
            let dir = URL(fileURLWithPath: parts[0], isDirectory: true)
            let chosen = parts.dropFirst().map { dir.appendingPathComponent($0) }
            panel.urls = chosen
            panel.url = chosen.first
        }
        return .OK
    }
}

/// Opens URLs with the shell of the system and shows files in Explorer.
@MainActor
final class Win32WorkspaceOpener: NSWorkspaceOpener {
    func open(_ url: URL) -> Bool {
        let verb = Array("open".utf16) + [0]
        let target = Array((url.isFileURL ? url.path : url.absoluteString).utf16) + [0]
        let result = verb.withUnsafeBufferPointer { v in
            target.withUnsafeBufferPointer { t in
                ShellExecuteW(nil, v.baseAddress, t.baseAddress, nil, nil, SW_SHOWNORMAL)
            }
        }
        return Int(bitPattern: result) > 32
    }

    func activateFileViewerSelecting(_ fileURLs: [URL]) {
        for url in fileURLs where url.isFileURL {
            let winPath = url.path.replacingOccurrences(of: "/", with: "\\")
            let trimmed = winPath.hasPrefix("\\") && winPath.dropFirst().dropFirst().first == ":"
                ? String(winPath.dropFirst())
                : winPath
            let args = "/select,\"\(trimmed)\""
            "open".withCString(encodedAs: UTF16.self) { op in
                "explorer.exe".withCString(encodedAs: UTF16.self) { exe in
                    args.withCString(encodedAs: UTF16.self) { params in
                        _ = ShellExecuteW(nil, op, exe, params, nil, SW_SHOWNORMAL)
                    }
                }
            }
        }
    }
}
