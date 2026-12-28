import Foundation

// MARK: - Pending members of NSApplication

extension NSApplication {
    /// Lo que la app contesta cuando el sistema le pide terminar
    /// (`AppKit.NSApplication.TerminateReply`). Sus casos guardan los valores de AppKit.
    public enum TerminateReply: Int, Sendable {
        /// La app acepta terminar ahora.
        case terminateNow = 0
        /// La app pide esperar: terminará más tarde por su cuenta.
        case terminateCancel = 1
        /// La app terminará más tarde; el aviso de cierre se rehace entonces.
        case terminateLater = 2
    }

    /// The main document window used for application actions.
    public var mainWindow: NSWindow? {
        get { pendingMainWindow }
        set { pendingMainWindow = newValue }
    }

    /// El menú principal de la app, el que muestra la barra del sistema
    /// (`AppKit.NSApplication.mainMenu`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; la barra de Windows no
    ///   se construye a partir de él todavía.
    public var mainMenu: NSMenu? {
        get { AtomicKitPending.note("NSApplication.mainMenu"); return pendingMainMenu }
        set {
            AtomicKitPending.note("NSApplication.mainMenu")
            pendingMainMenu = newValue
        }
    }

    /// El aspecto con el que la app dibuja sus controles
    /// (`AppKit.NSApplication.effectiveAppearance`).
    ///
    /// - Note: Pending in AtomicKit: devuelve una apariencia clara fija; no sigue al
    ///   aspecto elegido del sistema todavía.
    public var effectiveAppearance: NSAppearance {
        AtomicKitPending.note("NSApplication.effectiveAppearance")
        return NSAppearance(named: .aqua) ?? NSAppearance(named: .darkAqua)!
    }

    /// El aspecto que la app pide para sus controles (`AppKit.NSApplication.appearance`).
    ///
    /// - Note: Pending in AtomicKit: se guarda y se devuelve; no cambia el aspecto de
    ///   los controles todavía.
    public var appearance: NSAppearance? {
        get { AtomicKitPending.note("NSApplication.appearance"); return pendingAppearance }
        set {
            AtomicKitPending.note("NSApplication.appearance")
            pendingAppearance = newValue
        }
    }

    /// Pide a la app que termine (`AppKit.NSApplication.terminate(_:)`).
    ///
    /// - Note: Pending in AtomicKit: no hace nada todavía; el cierre de la app pasa por
    ///   otras vías.
    public func terminate(_ sender: Any?) {
        AtomicKitPending.note("NSApplication.terminate(_:)")
    }
}
