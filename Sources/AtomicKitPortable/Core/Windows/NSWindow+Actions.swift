#if !canImport(AppKit)
extension NSWindow {
    /// The responder with keyboard focus in this window.
    public var firstResponder: NSResponder? {
        if let view = focusedResponder as? NSView, view.window !== self { return self }
        return focusedResponder ?? self
    }

    /// Changes the first responder after asking the previous one to resign.
    @discardableResult
    public func makeFirstResponder(_ responder: NSResponder?) -> Bool {
        let proposed = responder ?? self
        guard proposed !== firstResponder else { return true }
        if let view = proposed as? NSView, view.window !== self { return false }
        guard firstResponder?.resignFirstResponder() != false else { return false }
        if proposed === self || (proposed.acceptsFirstResponder && proposed.becomeFirstResponder()) {
            focusedResponder = proposed === self ? nil : proposed
        } else {
            focusedResponder = nil
        }
        return true
    }

    /// Whether this window can become the main document window.
    public var canBecomeMain: Bool {
        #if os(Windows)
        guard !isPopoverWindow, !isNonActivatingPanel else { return false }
        #endif
        return !(self is NSPanel) &&
            !styleMask.contains(.docModalWindow) &&
            (styleMask.contains(.titled) || styleMask.contains(.resizable))
    }

    /// Makes this the main document window if it is eligible.
    public func makeMain() {
        if canBecomeMain { NSApp.mainWindow = self }
    }

    func actionEventView(for event: NSEvent, root: NSView) -> NSView {
        let view: NSView
        switch event.type {
        case .leftMouseDown:
            view = root.actionHitView(at: root.actionLocation(fromWindow: event.locationInWindow))
            mouseActionView = view
            if view.acceptsFirstResponder { makeFirstResponder(view) }
        case .leftMouseDragged, .leftMouseUp:
            view = mouseActionView ?? root
            if event.type == .leftMouseUp { mouseActionView = nil }
        case .scrollWheel:
            // The wheel scrolls the scroll view under the pointer, as on the Mac; without one, the content hears it.
            var hit: NSView? = root.actionHitView(at: root.actionLocation(fromWindow: event.locationInWindow))
            while let candidate = hit, !(candidate is NSScrollView) { hit = candidate.superview }
            return hit ?? root
        default:
            return root
        }

        for responder in ActionDispatcher.chain(startingAt: view, next: { ($0 as? NSView)?.nextResponder }) {
            guard let responder = responder as? NSView else { break }
            for gestureRecognizer in responder.attachedGestureRecognizers {
                gestureRecognizer.receive(event)
            }
        }
        return view
    }
}
#endif
