#if !canImport(AppKit)
import Foundation

/// Supplies the records shown in a table.
///
/// - Note: Pending in AtomicKit: Defines the callbacks in Swift. The corresponding control does not dispatch them yet.
@MainActor
public protocol NSTableViewDataSource: AnyObject {
    /// Asks how many rows the table displays.
    ///
    /// - Note: Pending in AtomicKit: The control does not invoke this callback yet.
    func numberOfRows(in tableView: NSTableView) -> Int
}

extension NSTableViewDataSource {
    /// Asks how many rows the table displays.
    ///
    /// - Note: Pending in AtomicKit: Supplies the default for an optional callback.
    public func numberOfRows(in tableView: NSTableView) -> Int {
        AtomicKitPending.note("NSTableViewDataSource.numberOfRows(in:)")
        return 0
    }
}
#endif
