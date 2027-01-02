#if !canImport(AppKit)
import Foundation

/// Supplies the records shown in a table (`AppKit.NSTableViewDataSource`).
@MainActor
public protocol NSTableViewDataSource: AnyObject {
    /// Asks how many rows the table displays.
    func numberOfRows(in tableView: NSTableView) -> Int
}

extension NSTableViewDataSource {
    /// A data source that does not say has no rows.
    public func numberOfRows(in tableView: NSTableView) -> Int { 0 }
}
#endif
