#if !canImport(AppKit)
import Foundation

extension NSMenu {
    /// Updates the menu's items using the current responder chain.
    @MainActor
    public func update() {
        update(contextView: nil)
    }

    @MainActor
    package func update(contextView: NSView?) {
        delegate?.menuNeedsUpdate(self)
        guard autoenablesItems else { return }
        let candidates = NSApp.actionCandidates(contextView: contextView)
        for item in items {
            if item.submenu != nil || item.action != nil {
                item.isEnabled = true
                continue
            }
            item.isEnabled = NSApp.actionDispatcher.isEnabled(
                for: item.selectorAction?.rawValue, to: item.target, candidates: candidates
            ) { target in
                if let validator = target as? any NSMenuItemValidation {
                    return validator.validateMenuItem(item)
                }
                if let validator = target as? any NSUserInterfaceValidations {
                    return validator.validateUserInterfaceItem(item)
                }
                return true
            }
        }
    }

    /// Invokes the action for an enabled command at the given index.
    @MainActor
    public func performActionForItem(at index: Int) {
        guard items.indices.contains(index) else { return }
        performAction(for: items[index], contextView: nil)
    }

    @MainActor
    package func performAction(for item: NSMenuItem, contextView: NSView?) {
        guard item.isEnabled, item.submenu == nil else { return }
        let userInfo = ["MenuItem": item]
        if let action: () -> Void = item.action {
            NotificationCenter.default.post(name: Self.willSendActionNotification, object: self, userInfo: userInfo)
            action()
        } else if let action = item.selectorAction {
            NotificationCenter.default.post(name: Self.willSendActionNotification, object: self, userInfo: userInfo)
            NSApp.actionDispatcher.send(
                action.rawValue, to: item.target, from: item,
                candidates: NSApp.actionCandidates(contextView: contextView)
            )
        } else {
            return
        }
        NotificationCenter.default.post(name: Self.didSendActionNotification, object: self, userInfo: userInfo)
    }
}
#endif
