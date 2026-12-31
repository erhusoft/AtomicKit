#if os(Windows)
import AtomicKitPortable
import Foundation
import CAtomicKitWin
import WinSDK

// ── El puente de OLE Drag & Drop ────────────────────────────────────────────
// Las ventanas registran un handler por su hwnd; los callbacks del shim llegan
// en el hilo principal (el del loop STA de OLE) y se reparten por hwnd.

@MainActor package final class WindowsDnDRouter {
    package static let shared = WindowsDnDRouter()

    /// What a drag carries: items, each with its types and their data, as in `NSPasteboard`.
    package typealias Items = [[(type: NSPasteboard.PasteboardType, data: Data)]]

    /// What is told of a drag. Its items are read only when they are asked for, and only during the call: OLE gives
    /// what is dragged for that long.
    package struct Handler {
        package init(enter: @escaping (_ x: Int32, _ y: Int32, _ payloadId: UInt64, _ items: () -> Items) -> Int32 = { _, _, _, _ in 0 },
                    over: @escaping (_ x: Int32, _ y: Int32, _ payloadId: UInt64, _ items: () -> Items) -> Int32 = { _, _, _, _ in 0 },
                    leave: @escaping () -> Void = {},
                    drop: @escaping (_ x: Int32, _ y: Int32, _ payloadId: UInt64, _ items: () -> Items) -> Void = { _, _, _, _ in }) {
            self.enter = enter
            self.over = over
            self.leave = leave
            self.drop = drop
        }

        /// The drag entered the window: returns the allowed effect (1 = copy).
        package var enter: (_ x: Int32, _ y: Int32, _ payloadId: UInt64, _ items: () -> Items) -> Int32
        /// It moves over the window: returns the allowed effect.
        package var over: (_ x: Int32, _ y: Int32, _ payloadId: UInt64, _ items: () -> Items) -> Int32
        /// It left the window.
        package var leave: () -> Void
        /// It was dropped on the window, with the id of the payload of this app (0 when it comes from another one)
        /// and what it carries.
        package var drop: (_ x: Int32, _ y: Int32, _ payloadId: UInt64, _ items: () -> Items) -> Void
    }

    package private(set) var routes: [UInt: Handler] = [:]

    /// What a drag of OLE carries, read from its `IDataObject` while the call that brought it lasts.
    struct Dragged: Win32Pasteboard.Source {
        let object: UnsafeMutableRawPointer

        func formats() -> [UINT] {
            let count = atkwin_data_formats(object, nil, 0)
            guard count > 0 else { return [] }
            var formats = [UInt32](repeating: 0, count: Int(count))
            let read = atkwin_data_formats(object, &formats, count)
            return Array(formats.prefix(Int(min(read, count))))
        }

        func data(_ format: UINT) -> Data? {
            var size: Int64 = 0
            guard let bytes = atkwin_data_copy(object, format, &size) else { return nil }
            defer { atkwin_free(bytes) }
            return Data(bytes: bytes, count: Int(size))
        }
    }

    private static func items(of data: UnsafeMutableRawPointer?) -> Items {
        guard let data else { return [] }
        return Win32Pasteboard.items(from: Dragged(object: data))
    }

    private static let cEnter: @convention(c) (UnsafeMutableRawPointer?, Int32, Int32, UInt64, UnsafeMutableRawPointer?) -> Int32 = { hwnd, x, y, id, data in
        nonisolated(unsafe) let (key, data) = (UInt(bitPattern: hwnd), data)
        return MainActor.assumeIsolated { shared.routes[key]?.enter(x, y, id) { items(of: data) } ?? 0 }
    }
    private static let cOver: @convention(c) (UnsafeMutableRawPointer?, Int32, Int32, UInt64, UnsafeMutableRawPointer?) -> Int32 = { hwnd, x, y, id, data in
        nonisolated(unsafe) let (key, data) = (UInt(bitPattern: hwnd), data)
        return MainActor.assumeIsolated { shared.routes[key]?.over(x, y, id) { items(of: data) } ?? 0 }
    }
    private static let cLeave: @convention(c) (UnsafeMutableRawPointer?) -> Void = { hwnd in
        nonisolated(unsafe) let key = UInt(bitPattern: hwnd)
        MainActor.assumeIsolated { shared.routes[key]?.leave() }
    }
    private static let cDrop: @convention(c) (UnsafeMutableRawPointer?, Int32, Int32, UInt64, UnsafeMutableRawPointer?) -> Void = { hwnd, x, y, id, data in
        nonisolated(unsafe) let (key, data) = (UInt(bitPattern: hwnd), data)
        MainActor.assumeIsolated { shared.routes[key]?.drop(x, y, id) { items(of: data) } }
    }

    /// Registers the window as a drop target of OLE, with the handler of its views.
    package func register(hwnd: UInt, handler: Handler) {
        routes[hwnd] = handler
        var callbacks = AtkDndCallbacks(
            dragEnter: Self.cEnter, dragOver: Self.cOver, dragLeave: Self.cLeave, dropped: Self.cDrop)
        atkwin_drop_register(UnsafeMutableRawPointer(bitPattern: hwnd), &callbacks)
    }

    package func unregister(hwnd: UInt) {
        routes[hwnd] = nil
        atkwin_drop_unregister(UnsafeMutableRawPointer(bitPattern: hwnd))
    }

    /// Starts a drag of OLE from the window: it carries the id of the payload of this app, for its windows, and
    /// `items` in the formats of the system, for the other apps, with the effects it allows (`DROPEFFECT_*`). It runs
    /// its own loop and returns the effect with which it ended.
    package func beginDrag(hwnd: UInt, payloadId: UInt64, items: Items, effects: Int32) -> Int32 {
        let formats = Win32Pasteboard.formats(of: items)
        return withFormats(formats[...]) { list in
            nonisolated(unsafe) let pointer = UnsafeMutableRawPointer(bitPattern: hwnd)
            return list.withUnsafeBufferPointer {
                atkwin_drag_begin(pointer, payloadId, $0.baseAddress, Int32($0.count), effects)
            }
        }
    }

    /// Runs `body` with what a drag of `items` gives the other apps, read as a target of OLE reads it.
    func withDragData<Result>(payloadId: UInt64, items: Items, _ body: (Dragged) -> Result) -> Result {
        withFormats(Win32Pasteboard.formats(of: items)[...]) { list in
            let object = list.withUnsafeBufferPointer { atkwin_drag_data(payloadId, $0.baseAddress, Int32($0.count)) }
            defer { atkwin_release(object) }
            return body(Dragged(object: object!))
        }
    }

    /// Runs `body` with the formats as the shim takes them, while their bytes are there.
    private func withFormats<Result>(_ formats: ArraySlice<(format: UINT, data: Data)>, _ list: [AtkDragFormat] = [],
                                     _ body: ([AtkDragFormat]) -> Result) -> Result {
        guard let first = formats.first else { return body(list) }
        return first.data.withUnsafeBytes { bytes in
            let format = AtkDragFormat(format: first.format, bytes: bytes.bindMemory(to: UInt8.self).baseAddress,
                                       size: Int64(bytes.count))
            return withFormats(formats.dropFirst(), list + [format], body)
        }
    }
}

// ── El puente de UI Automation ──────────────────────────────────────────────
@MainActor package final class WindowsUIA {
    package static let shared = WindowsUIA()

    /// Puts the tree of accessibility of a window up to date (UIA reads it from its own threads).
    package func setTree(hwnd: UInt, nodes: [AtkUiaNode]) {
        atkwin_uia_attach(UnsafeMutableRawPointer(bitPattern: hwnd))
        nodes.withUnsafeBufferPointer { buffer in
            atkwin_uia_set_tree(UnsafeMutableRawPointer(bitPattern: hwnd), buffer.baseAddress, Int32(nodes.count))
        }
    }

    package func detach(hwnd: UInt) {
        Win32Accessibility.trees[hwnd] = nil
        atkwin_uia_detach(UnsafeMutableRawPointer(bitPattern: hwnd))
    }
}
#endif
