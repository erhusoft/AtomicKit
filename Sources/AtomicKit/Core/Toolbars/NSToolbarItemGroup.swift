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

    private var pendingSubitems: [NSToolbarItem] = []

    /// The commands that belong to the group.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var subitems: [NSToolbarItem] {
        get {
            AtomicKitPending.note("NSToolbarItemGroup.subitems")
            return pendingSubitems
        }
        set {
            AtomicKitPending.note("NSToolbarItemGroup.subitems")
            pendingSubitems = newValue
        }
    }

    private var pendingControlRepresentation: NSToolbarItemGroup.ControlRepresentation = .automatic

    /// The presentation of the group.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var controlRepresentation: NSToolbarItemGroup.ControlRepresentation {
        get {
            AtomicKitPending.note("NSToolbarItemGroup.controlRepresentation")
            return pendingControlRepresentation
        }
        set {
            AtomicKitPending.note("NSToolbarItemGroup.controlRepresentation")
            pendingControlRepresentation = newValue
        }
    }

    private var pendingSelectionMode: NSToolbarItemGroup.SelectionMode = .selectOne

    /// The selection rule for the group.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var selectionMode: NSToolbarItemGroup.SelectionMode {
        get {
            AtomicKitPending.note("NSToolbarItemGroup.selectionMode")
            return pendingSelectionMode
        }
        set {
            AtomicKitPending.note("NSToolbarItemGroup.selectionMode")
            pendingSelectionMode = newValue
        }
    }

    /// Creates an empty toolbar group.
    ///
    /// - Note: Pending in AtomicKit: Stores the identifier and empty group configuration.
    public override init(itemIdentifier: NSToolbarItem.Identifier) {
        AtomicKitPending.note("NSToolbarItemGroup.init(itemIdentifier:)")
        super.init(itemIdentifier: itemIdentifier)
    }
}
#endif
