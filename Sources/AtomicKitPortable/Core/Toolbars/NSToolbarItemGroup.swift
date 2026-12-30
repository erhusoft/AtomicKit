#if !canImport(AppKit)
import Foundation

/// A toolbar item representing related commands.
///
/// - Note: Pending in AtomicKit: Stores group configuration and the child items. Group presentation is pending.
open class NSToolbarItemGroup: NSToolbarItem {
    /// How related commands are presented.
    public enum ControlRepresentation: Int, Sendable {
        /// Chooses the presentation from available space.
        case automatic = 0
        /// Displays the controls together.
        case expanded = 1
        /// Displays the controls through a menu.
        case collapsed = 2
    }

    /// How the group tracks selections.
    public enum SelectionMode: Int, Sendable {
        /// Allows one selected command.
        case selectOne = 0
        /// Allows multiple selected commands.
        case selectAny = 1
        /// Uses a temporary selection while interacting.
        case momentary = 2
    }

    /// The commands that belong to the group (`AppKit.NSToolbarItemGroup.subitems`).
    open var subitems: [NSToolbarItem] = []

    /// The presentation of the group (`AppKit.NSToolbarItemGroup.controlRepresentation`).
    open var controlRepresentation: NSToolbarItemGroup.ControlRepresentation = .automatic

    /// The selection rule for the group (`AppKit.NSToolbarItemGroup.selectionMode`).
    open var selectionMode: NSToolbarItemGroup.SelectionMode = .selectOne

    /// Creates an empty toolbar group.
    public override init(itemIdentifier: NSToolbarItem.Identifier) {
        super.init(itemIdentifier: itemIdentifier)
    }
}
#endif
