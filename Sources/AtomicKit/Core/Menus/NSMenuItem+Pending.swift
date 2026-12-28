#if !canImport(AppKit)
extension NSMenuItem {
    /// The receiver of the named action. A nil receiver uses the menu's responder route.
    public var target: AnyObject? {
        get { actionTarget }
        set { actionTarget = newValue }
    }

    /// Creates an empty menu item.
    public convenience init() {
        self.init(title: "")
    }
}

/// Exposes the named action of a menu item alongside its existing Swift closure.
public protocol NSMenuItemSelectorAction: AnyObject {}

extension NSMenuItem: NSMenuItemSelectorAction, NSValidatedUserInterfaceItem {}

extension NSMenuItemSelectorAction where Self: NSMenuItem {
    /// The registered name of the menu command.
    ///
    /// Use the initializer with a Swift closure for a command local to the item.
    /// Assigning a selector replaces any closure previously set on the item.
    public var action: Selector? {
        get { selectorAction }
        set {
            let closure: (() -> Void)? = nil
            action = closure
            selectorAction = newValue
        }
    }
}
#endif
