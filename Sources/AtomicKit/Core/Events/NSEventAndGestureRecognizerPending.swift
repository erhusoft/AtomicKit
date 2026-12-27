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

// MARK: - Pending members of NSView

#if !canImport(AppKit)
extension NSView {
    /// Añade el reconocedor de gestos a la vista (`AppKit.NSView.addGestureRecognizer(_:)`).
    ///
    /// - Note: Pending in AtomicKit: guarda nada todavía; ningún gesto se reconoce
    ///   todavía.
    public func addGestureRecognizer(_ recognizer: NSGestureRecognizer) {
        AtomicKitPending.note("NSView.addGestureRecognizer(_:)")
    }
}
#endif
