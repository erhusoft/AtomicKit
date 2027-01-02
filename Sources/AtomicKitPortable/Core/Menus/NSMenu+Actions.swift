#if !canImport(AppKit)
import Foundation

extension NSMenu {
    /// Gets the menu ready to be shown for `contextView`: the delegate fills it, unless it already did for this
    /// showing, and `update()` enables its items.
    @MainActor
    package func prepareToOpen(contextView: NSView?) {
        if !delegateWasAskedToUpdate { delegate?.menuNeedsUpdate(self) }
        contextViewForUpdate = contextView
        update()
        contextViewForUpdate = nil
    }

    /// Shows a menu for a view where an event happened, as a context menu (`AppKit.NSMenu.popUpContextMenu(_:with:for:)`).
    /// As in AppKit, the delegate fills the menu, then hears it will open, the view hears it too, and after it closes
    /// both hear that.
    @MainActor
    public class func popUpContextMenu(_ menu: NSMenu, with event: NSEvent, for view: NSView) {
        menu.delegate?.menuNeedsUpdate(menu)
        menu.delegateWasAskedToUpdate = true
        defer { menu.delegateWasAskedToUpdate = false }
        menu.delegate?.menuWillOpen(menu)
        view.willOpenMenu(menu, with: event)
        _ = menu.popUp(positioning: nil, at: event.locationInWindow, in: view)
        menu.delegate?.menuDidClose(menu)
        view.didCloseMenu(menu, with: event)
    }

    /// Enables the items by their actions, through the responder chain of `contextView`.
    @MainActor
    package func update(contextView: NSView?) {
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
    /// Runs the item of this menu, or of the menus under it, whose key equivalent is the key of `event`, and says
    /// whether there was one (`AppKit.NSMenu.performKeyEquivalent(with:)`). The menus are brought up to date first, so
    /// a delegate can fill them; a disabled item leaves the key to others.
    @MainActor
    public func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown, let typed = event.charactersIgnoringModifiers?.lowercased(), !typed.isEmpty else { return false }
        prepareToOpen(contextView: nil)
        let relevant: NSEventModifierFlags = [.command, .shift, .option, .control]
        let held = event.modifierFlags.intersection(relevant)
        for item in items {
            if let submenu = item.submenu {
                if submenu.performKeyEquivalent(with: event) { return true }
                continue
            }
            let key = item.keyEquivalent
            guard !key.isEmpty, key.lowercased() == typed else { continue }
            var wanted = item.keyEquivalentModifierMask.intersection(relevant)
            // A capital letter asks for Shift, as in AppKit.
            if key != key.lowercased() { wanted.insert(.shift) }
            guard held == wanted, item.isEnabled else { continue }
            performAction(for: item, contextView: nil)
            return true
        }
        return false
    }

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
