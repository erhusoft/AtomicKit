import Foundation

// MARK: - Pending members of NSCursor

extension NSCursor {
    /// La pila de cursores que `push()` guarda para `pop()`.
    private static var pendingStack: [NSCursor] = []

    /// Guarda el cursor actual en la pila de cursores (`AppKit.NSCursor.push()`).
    ///
    /// Implementado de verdad: guarda el cursor actual en una pila propia.
    public func push() {
        Self.pendingStack.append(self)
    }

    /// Devuelve el último cursor guardado con `push()`
    /// (`AppKit.NSCursor.pop()`).
    ///
    /// Implementado de verdad: recupera de la pila propia y lo vuelve actual.
    public static func pop() {
        guard let restored = pendingStack.popLast() else { return }
        restored.set()
    }
}

// MARK: - Pending members of NSAppearance

extension NSAppearance {
    /// El aspecto con el que se está dibujando ahora
    /// (`AppKit.NSAppearance.currentDrawing()`).
    ///
    /// - Note: Pending in AtomicKit: devuelve una apariencia clara fija; no sigue al
    ///   aspecto del dibujo todavía.
    public static func currentDrawing() -> NSAppearance {
        AtomicKitPending.note("NSAppearance.currentDrawing()")
        return NSAppearance(named: .aqua) ?? NSAppearance(named: .darkAqua)!
    }
}
