import Foundation
#if canImport(AppKit)
import AppKit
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
        #else
        return NSEvent.cursorLocationSource?() ?? NSPoint(x: 0, y: 0)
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

    package func actionLocation(fromWindow point: NSPoint) -> NSPoint {
        // The frames up the hierarchy, less what each view scrolled its bounds.
        convert(point, from: nil)
    }

    func actionHitView(at point: NSPoint) -> NSView {
        for subview in subviews.reversed() where !subview.isHidden && subview.frame.contains(point) {
            return subview.actionHitView(at: subview.convert(point, from: self))
        }
        return self
    }
}

extension NSEvent {
    /// The same event at another place, for the view it is passed to.
    package func relocated(to location: NSPoint) -> NSEvent {
        let moved = NSEvent(type: type, location: location, modifierFlags: modifierFlags, timestamp: timestamp,
                            windowNumber: windowNumber, characters: characters,
                            charactersIgnoringModifiers: charactersIgnoringModifiers, keyCode: keyCode, deltaX: deltaX,
                            deltaY: deltaY, clickCount: clickCount)
        moved.isARepeat = isARepeat
        moved.window = window
        return moved
    }
}
#endif
