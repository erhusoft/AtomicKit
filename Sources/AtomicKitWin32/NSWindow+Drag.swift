// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import AtomicKitPortable
import Foundation

/// What a view under a drag of OLE is told of it (`AppKit.NSDraggingInfo`).
@MainActor
final class Win32DraggingInfo: NSDraggingInfo {
    let draggingSequenceNumber: Int
    var draggingLocation: NSPoint
    let draggingPasteboard: NSPasteboard
    let session: NSDraggingSession?

    /// `items` is what a drag of another app carries; one of this app has its own pasteboard.
    init(sequence: Int, location: NSPoint, session: NSDraggingSession?, items: () -> WindowsDnDRouter.Items) {
        draggingSequenceNumber = sequence
        draggingLocation = location
        self.session = session
        if let session {
            draggingPasteboard = session.draggingPasteboard
        } else {
            draggingPasteboard = NSPasteboard()
            draggingPasteboard.writeItems(items().map { types in
                let item = NSPasteboardItem()
                for (type, data) in types { _ = item.setData(data, forType: type) }
                return item
            })
        }
    }

    var draggingSource: Any? { session?.source }

    var draggingSourceOperationMask: NSDragOperation {
        guard let session else { return [.copy, .generic] }
        return session.source.draggingSession(session, sourceOperationMaskFor: .withinApplication)
    }
}

/// The drags of this app while OLE carries them, by the number it carries, and the drag over each window.
@MainActor
enum Win32Drags {
    static var sessions: [UInt64: NSDraggingSession] = [:]
    static var lastSequence = 0
    /// The drag over a window and the view it is over.
    static var current: [ObjectIdentifier: (info: Win32DraggingInfo, target: NSView?)] = [:]
}

extension NSWindow {
    /// The window takes drags of OLE while one of its views took drop types, as `registerForDraggedTypes(_:)` asks.
    func updateDropTarget() {
        guard let hwnd, !isPopoverWindow, !isNonActivatingPanel else { return }
        let key = UInt(bitPattern: hwnd)
        let wanted = contentView.map(Self.hasDropTypes) ?? false
        let registered = WindowsDnDRouter.shared.routes[key] != nil
        if wanted, !registered {
            WindowsDnDRouter.shared.register(hwnd: key, handler: .init(
                enter: { [weak self] x, y, id, items in self?.dragMoved(x, y, id, items, isNew: true) ?? 0 },
                over: { [weak self] x, y, id, items in self?.dragMoved(x, y, id, items, isNew: false) ?? 0 },
                leave: { [weak self] in self?.dragLeft() },
                drop: { [weak self] x, y, id, items in self?.dragDropped(x, y, id, items) }))
        } else if !wanted, registered {
            WindowsDnDRouter.shared.unregister(hwnd: key)
        }
    }

    private static func hasDropTypes(_ view: NSView) -> Bool {
        !view.registeredDraggedTypes.isEmpty || view.subviews.contains(where: hasDropTypes)
    }

    /// The view at `point` of the window, the deepest one, that takes drops.
    private func dropTarget(at point: NSPoint) -> NSView? {
        func find(_ view: NSView) -> NSView? {
            guard !view.isHidden, view.frameInWindow.contains(point) else { return nil }
            for subview in view.subviews.reversed() { if let hit = find(subview) { return hit } }
            return view.registeredDraggedTypes.isEmpty ? nil : view
        }
        return contentView.flatMap(find)
    }

    private func dragMoved(_ x: Int32, _ y: Int32, _ id: UInt64, _ items: () -> WindowsDnDRouter.Items, isNew: Bool) -> Int32 {
        let key = ObjectIdentifier(self)
        let point = convertPoint(fromScreen: NSPoint(x: Double(x), y: Double(y)))
        var drag = Win32Drags.current[key]
        if isNew || drag == nil {
            Win32Drags.lastSequence += 1
            drag = (Win32DraggingInfo(sequence: Win32Drags.lastSequence, location: point,
                                      session: id == 0 ? nil : Win32Drags.sessions[id], items: items), nil)
        }
        guard var drag else { return 0 }
        drag.info.draggingLocation = point
        let target = dropTarget(at: point)
        var operation: NSDragOperation = []
        if target !== drag.target {
            drag.target?.draggingExited(drag.info)
            operation = target?.draggingEntered(drag.info) ?? []
        } else {
            operation = target?.draggingUpdated(drag.info) ?? []
        }
        drag.target = target
        Win32Drags.current[key] = drag
        // The shim of OLE shows what is taken as a copy.
        return operation.isEmpty ? 0 : 1
    }

    private func dragLeft() {
        guard let drag = Win32Drags.current.removeValue(forKey: ObjectIdentifier(self)) else { return }
        drag.target?.draggingExited(drag.info)
    }

    private func dragDropped(_ x: Int32, _ y: Int32, _ id: UInt64, _ items: () -> WindowsDnDRouter.Items) {
        let key = ObjectIdentifier(self)
        let point = convertPoint(fromScreen: NSPoint(x: Double(x), y: Double(y)))
        let info = Win32Drags.current.removeValue(forKey: key)?.info
            ?? Win32DraggingInfo(sequence: Win32Drags.lastSequence + 1, location: point,
                                 session: id == 0 ? nil : Win32Drags.sessions[id], items: items)
        info.draggingLocation = point
        guard let target = dropTarget(at: point) else { return }
        guard target.prepareForDragOperation(info) else { return }
        if target.performDragOperation(info) { target.concludeDragOperation(info) }
    }

    /// Runs a drag of OLE for a drag that began in a view of this window: it carries the number of the drag, for the
    /// windows of this app, and its items, for the others. As in AppKit, it begins once the call that asked for it is over.
    func runDrag(_ session: NSDraggingSession) {
        guard let hwnd else { return }
        let key = UInt(bitPattern: hwnd), id = UInt64(session.draggingSequenceNumber)
        let items: WindowsDnDRouter.Items = (session.draggingPasteboard.pasteboardItems ?? []).map(\.orderedData)
        let effects = Self.effects(session.source.draggingSession(session, sourceOperationMaskFor: .outsideApplication))
        Win32Drags.sessions[id] = session
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                let effect = WindowsDnDRouter.shared.beginDrag(hwnd: key, payloadId: id, items: items, effects: effects)
                Win32Drags.sessions[id] = nil
                let operation: NSDragOperation = effect == 0 ? [] : (effect & 2) != 0 ? .move : (effect & 4) != 0 ? .link : .copy
                session.source.draggingSession(session, endedAt: NSEvent.mouseLocation, operation: operation)
            }
        }
    }

    /// The effects of OLE for what the source allows outside the app. Where it allows a copy, a copy is all that is
    /// offered: Explorer would otherwise move a file that is dragged to the same disk, and take it from where it was.
    static func effects(_ allowed: NSDragOperation) -> Int32 {
        let copy: Int32 = 1, move: Int32 = 2, link: Int32 = 4
        var effects: Int32 = 0
        if !allowed.intersection([.copy, .generic]).isEmpty { effects |= copy }
        if allowed.contains(.move), effects == 0 { effects |= move }
        if allowed.contains(.link) { effects |= link }
        return effects == 0 ? copy : effects
    }
}
#endif
