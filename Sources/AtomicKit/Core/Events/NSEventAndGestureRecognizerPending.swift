import Foundation
#if canImport(AppKit)
import AppKit
#endif
#if canImport(WinSDK)
import WinSDK
#endif

// MARK: - Members of NSEvent

extension NSEvent {
    /// Dónde está el apuntador en coordenadas de pantalla, sin importar qué ventana
    /// lo reciba (`AppKit.NSEvent.mouseLocation`).
    ///
    /// Implementado de verdad: en macOS consulta AppKit y en Windows `GetCursorPos`.
    public static var mouseLocation: NSPoint {
        #if canImport(AppKit)
        let location = AppKit.NSEvent.mouseLocation
        return NSPoint(x: location.x, y: location.y)
        #elseif canImport(WinSDK)
        var point = POINT(x: 0, y: 0)
        GetCursorPos(&point)
        return NSPoint(x: Double(point.x), y: Double(point.y))
        #else
        return NSPoint(x: 0, y: 0)
        #endif
    }
}

#if !canImport(AppKit)
extension NSView {
    /// Attaches a gesture recognizer to the view.
    public func addGestureRecognizer(_ gestureRecognizer: NSGestureRecognizer) {
        guard gestureRecognizer.view !== self else { return }
        gestureRecognizer.view?.removeGestureRecognizer(gestureRecognizer)
        attachedGestureRecognizers.append(gestureRecognizer)
        gestureRecognizer.view = self
    }

    /// Detaches a gesture recognizer from the view.
    public func removeGestureRecognizer(_ gestureRecognizer: NSGestureRecognizer) {
        guard gestureRecognizer.view === self else { return }
        attachedGestureRecognizers.removeAll { $0 === gestureRecognizer }
        gestureRecognizer.view = nil
    }

    func actionLocation(fromWindow point: NSPoint) -> NSPoint {
        ActionDispatcher.chain(startingAt: self, next: { ($0 as? NSView)?.nextResponder })
            .compactMap { $0 as? NSView }
            .reduce(point) { point, view in
                NSPoint(x: point.x - view.frame.origin.x, y: point.y - view.frame.origin.y)
            }
    }

    func actionHitView(at point: NSPoint) -> NSView {
        for subview in subviews.reversed() where !subview.pendingIsHidden && subview.frame.contains(point) {
            return subview.actionHitView(at: subview.convert(point, from: self))
        }
        return self
    }
}
#endif
