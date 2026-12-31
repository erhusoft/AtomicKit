// SPDX-License-Identifier: Apache-2.0
#if !canImport(AppKit)
import Foundation

extension NSLayoutConstraint {
    /// A side or a measure of a view (`AppKit.NSLayoutConstraint.Attribute`).
    public enum Attribute: Int, Sendable {
        case notAnAttribute = 0
        case left, right, top, bottom, leading, trailing, width, height, centerX, centerY, lastBaseline, firstBaseline
    }
}

/// A view that goes with the titlebar of a window, under the toolbar or beside it
/// (`AppKit.NSTitlebarAccessoryViewController`).
///
/// - Note: Pending in AtomicKit: on Windows the views at the bottom are shown, one under the other, under the toolbar.
@MainActor @preconcurrency
open class NSTitlebarAccessoryViewController: NSViewController {
    /// Where the view goes: under the toolbar with `.bottom` (`AppKit.NSTitlebarAccessoryViewController.layoutAttribute`).
    open var layoutAttribute: NSLayoutConstraint.Attribute = .bottom {
        didSet { window?.titlebarAccessoriesDidChange() }
    }

    /// Whether the view is left out (`AppKit.NSTitlebarAccessoryViewController.isHidden`).
    open var isHidden = false {
        didSet { window?.titlebarAccessoriesDidChange() }
    }

    /// The window it is in.
    package weak var window: NSWindow?
}

extension NSWindow {
    /// The accessory views of the titlebar, in order (`AppKit.NSWindow.titlebarAccessoryViewControllers`).
    public var titlebarAccessoryViewControllers: [NSTitlebarAccessoryViewController] {
        get { titlebarAccessoryStorage.compactMap { $0 as? NSTitlebarAccessoryViewController } }
        set {
            for controller in titlebarAccessoryViewControllers where controller.window === self { controller.window = nil }
            titlebarAccessoryStorage = newValue
            for controller in newValue { controller.window = self }
            titlebarAccessoriesDidChange()
        }
    }

    /// Adds an accessory view after the others (`AppKit.NSWindow.addTitlebarAccessoryViewController(_:)`).
    public func addTitlebarAccessoryViewController(_ childViewController: NSTitlebarAccessoryViewController) {
        titlebarAccessoryViewControllers.append(childViewController)
    }

    /// Puts an accessory view at `index` (`AppKit.NSWindow.insertTitlebarAccessoryViewController(_:at:)`).
    public func insertTitlebarAccessoryViewController(_ childViewController: NSTitlebarAccessoryViewController, at index: Int) {
        titlebarAccessoryViewControllers.insert(childViewController, at: max(0, min(index, titlebarAccessoryStorage.count)))
    }

    /// Takes away the accessory view at `index` (`AppKit.NSWindow.removeTitlebarAccessoryViewController(at:)`).
    public func removeTitlebarAccessoryViewController(at index: Int) {
        guard titlebarAccessoryStorage.indices.contains(index) else { return }
        titlebarAccessoryViewControllers.remove(at: index)
    }

    /// The views under the toolbar: those of the accessories at the bottom that show.
    package var bottomTitlebarAccessoryViews: [NSView] {
        titlebarAccessoryViewControllers.filter { $0.layoutAttribute == .bottom && !$0.isHidden }.map(\.view)
    }

    func titlebarAccessoriesDidChange() {
        #if os(Windows)
        NSWindow.platform?.titlebarAccessoriesDidChange(in: self)
        #endif
    }
}
#endif
