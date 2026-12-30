#if !canImport(AppKit)
extension NSApplication {
    /// Registers an action for a Swift object, including responders and delegates.
    ///
    /// Use the first closure parameter to refer to the receiver. AtomicKit keeps
    /// a weak reference to the receiver. Registering the same name again replaces
    /// the previous handler.
    ///
    /// ```swift
    /// let save = Selector("save:")
    /// NSApp.registerAction(save, on: documentController) { controller, _ in
    ///     controller.save()
    /// }
    /// button.target = documentController
    /// button.action = save
    /// ```
    ///
    /// Use a named ``Selector`` for commands that participate in responder lookup
    /// or menu validation. For a local button action, prefer ``NSControl/onAction``.
    public func registerAction<Target: AnyObject>(
        _ action: Selector, on target: Target, handler: @escaping @MainActor (Target, Any?) -> Void
    ) {
        actionDispatcher.register(action.rawValue, on: target, handler: handler)
    }

    /// Removes the handler for a named action on the given receiver.
    public func unregisterAction(_ action: Selector, from target: AnyObject) {
        actionDispatcher.unregister(action.rawValue, from: target)
    }

    /// Sends the action to the supplied target or to the first registered receiver
    /// in the key window, main window and application responder routes.
    ///
    /// Returns whether a handler received the action.
    @discardableResult
    public func sendAction(_ action: Selector, to target: Any?, from sender: Any?) -> Bool {
        actionDispatcher.send(action.rawValue, to: target.map { $0 as AnyObject }, from: sender, candidates: actionCandidates())
    }

    /// Attempts an action on the application, then on its delegate.
    @discardableResult
    public func tryToPerform(_ action: Selector, with object: Any?) -> Bool {
        actionDispatcher.send(action.rawValue, to: nil, from: object, candidates: [self, delegate as AnyObject?].compactMap { $0 })
    }

    func actionCandidates(contextView: NSView? = nil) -> [AnyObject] {
        func route(_ window: NSWindow, startingAt responder: NSResponder?) -> ActionDispatcher.WindowRoute {
            .init(window: window, firstResponder: responder, delegate: window.delegate)
        }

        if let contextView, let window = contextView.window {
            return ActionDispatcher.candidates(
                key: route(window, startingAt: contextView), main: nil,
                application: self, delegate: delegate, next: { ($0 as? NSResponder)?.nextResponder }
            )
        }
        return ActionDispatcher.candidates(
            key: keyWindow.map { route($0, startingAt: $0.firstResponder) },
            main: mainWindow.map { route($0, startingAt: $0.firstResponder) },
            application: self, delegate: delegate, next: { ($0 as? NSResponder)?.nextResponder }
        )
    }
}
#endif
