// SPDX-License-Identifier: Apache-2.0
import Foundation
import WinSDK
import AtomicKitPortable

/// The Windows clipboard, as text (`CF_UNICODETEXT`).
final class Win32Pasteboard: NSPasteboardSystemBackend {
    var changeCount: Int { Int(GetClipboardSequenceNumber()) }

    func clear() {
        guard OpenClipboard(nil) else { return }
        EmptyClipboard()
        CloseClipboard()
    }

    func setString(_ string: String) -> Bool {
        guard OpenClipboard(nil) else { return false }
        defer { CloseClipboard() }
        EmptyClipboard()
        let utf16 = Array(string.utf16) + [0]
        let byteCount = utf16.count * MemoryLayout<UInt16>.stride
        guard let hGlobal = GlobalAlloc(UINT(GHND), numericCast(byteCount)) else { return false }
        guard let pGlobal = GlobalLock(hGlobal) else { GlobalFree(hGlobal); return false }
        _ = memcpy(pGlobal, utf16, byteCount)
        GlobalUnlock(hGlobal)
        // When the clipboard takes the memory it owns it; otherwise it is still ours to free.
        if SetClipboardData(UINT(CF_UNICODETEXT), hGlobal) == nil { GlobalFree(hGlobal); return false }
        return true
    }

    func string() -> String? {
        guard OpenClipboard(nil) else { return nil }
        defer { CloseClipboard() }
        guard let hData = GetClipboardData(UINT(CF_UNICODETEXT)), let pData = GlobalLock(hData) else { return nil }
        defer { GlobalUnlock(hData) }
        return String(decodingCString: pData.assumingMemoryBound(to: UInt16.self), as: UTF16.self)
    }
}
