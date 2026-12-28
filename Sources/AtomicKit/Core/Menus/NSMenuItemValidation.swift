#if !canImport(AppKit)
/// Lets the resolved target decide whether a menu item is available.
@MainActor
public protocol NSMenuItemValidation: AnyObject {
    /// Returns whether the supplied menu item should be enabled.
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool
}

/// The action and tag exposed to a general user interface validator.
@MainActor
public protocol NSValidatedUserInterfaceItem: AnyObject {
    /// The item's registered action name.
    var action: Selector? { get }

    /// The application-defined identifier for the item.
    var tag: Int { get }
}

/// Supplies validation shared by user interface commands.
@MainActor
public protocol NSUserInterfaceValidations: AnyObject {
    /// Returns whether the supplied command is available.
    func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool
}
#endif
