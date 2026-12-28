#if canImport(AppKit)
import AppKit
import Foundation
import ObjectiveC.runtime
import Testing

@MainActor private final class ActionTrace: NSObject {
    var hits: [String] = []
}

@MainActor private enum TestActionWindows {
    static var key: AppKit.NSWindow?
    static var main: AppKit.NSWindow?
}

extension AppKit.NSApplication {
    @objc fileprivate var atomicKitTestKeyWindow: AppKit.NSWindow? { TestActionWindows.key }
    @objc fileprivate var atomicKitTestMainWindow: AppKit.NSWindow? { TestActionWindows.main }

    @objc fileprivate func atomicKitChainAction(_ sender: ActionTrace) {
        sender.hits.append("application")
    }
}

@MainActor private final class ActionView: AppKit.NSView {
    let name: String
    var handlesAction = true
    override var acceptsFirstResponder: Bool { true }

    init(_ name: String) {
        self.name = name
        super.init(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
    }

    required init?(coder: NSCoder) { nil }

    override func responds(to selector: Selector!) -> Bool {
        if selector == #selector(atomicKitChainAction(_:)) { return MainActor.assumeIsolated { handlesAction } }
        return super.responds(to: selector)
    }

    @objc func atomicKitChainAction(_ sender: ActionTrace) { sender.hits.append(name) }
}

@MainActor private final class ActionWindow: AppKit.NSWindow {
    var handlesAction = true

    override func responds(to selector: Selector!) -> Bool {
        if selector == #selector(atomicKitChainAction(_:)) { return MainActor.assumeIsolated { handlesAction } }
        return super.responds(to: selector)
    }

    @objc func atomicKitChainAction(_ sender: ActionTrace) {
        sender.hits.append(title)
    }
}

@MainActor private final class ActionWindowDelegate: NSObject, AppKit.NSWindowDelegate {
    let name: String
    var handlesAction = true

    init(_ name: String) { self.name = name }

    override func responds(to selector: Selector!) -> Bool {
        if selector == #selector(atomicKitChainAction(_:)) { return MainActor.assumeIsolated { handlesAction } }
        return super.responds(to: selector)
    }

    @objc func atomicKitChainAction(_ sender: ActionTrace) { sender.hits.append(name) }
}

@MainActor private final class ActionAppDelegate: NSObject, AppKit.NSApplicationDelegate {
    @objc func atomicKitDelegateAction(_ sender: ActionTrace) {
        sender.hits.append("application delegate")
    }
}

@MainActor private final class NativeMenuTarget: NSObject, AppKit.NSMenuItemValidation {
    var allowsAction = false
    func validateMenuItem(_ menuItem: AppKit.NSMenuItem) -> Bool { allowsAction }
    @objc func atomicKitMenuAction(_ sender: AppKit.NSMenuItem) {}
}

extension AtomicKitNativeMacTests {
    @Test
    @MainActor
    func nativeActionSearchOrder() throws {
        let app = AppKit.NSApplication.shared
        let priorDelegate = app.delegate
        let appDelegate = ActionAppDelegate()
        app.delegate = appDelegate
        defer { app.delegate = priorDelegate }

        func window(_ title: String) -> ActionWindow {
            let window = ActionWindow(
                contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                styleMask: [.titled], backing: .buffered, defer: false
            )
            window.title = title
            window.isReleasedWhenClosed = false
            return window
        }

        let main = window("main window")
        let key = window("key window")
        defer { key.close(); main.close() }
        let keyDelegate = ActionWindowDelegate("key delegate")
        let mainDelegate = ActionWindowDelegate("main delegate")
        key.delegate = keyDelegate
        main.delegate = mainDelegate

        let parent = ActionView("superview")
        let first = ActionView("first responder")
        let mainView = ActionView("main first responder")
        main.contentView = mainView
        key.contentView = parent
        parent.addSubview(first)
        // Supply the windows in this test process without requesting desktop focus.
        // AppKit still performs the target lookup and sends each action.
        let keyGetter = try #require(class_getInstanceMethod(AppKit.NSApplication.self, #selector(getter: AppKit.NSApplication.keyWindow)))
        let mainGetter = try #require(class_getInstanceMethod(AppKit.NSApplication.self, #selector(getter: AppKit.NSApplication.mainWindow)))
        let testKeyGetter = try #require(class_getInstanceMethod(AppKit.NSApplication.self, #selector(getter: AppKit.NSApplication.atomicKitTestKeyWindow)))
        let testMainGetter = try #require(class_getInstanceMethod(AppKit.NSApplication.self, #selector(getter: AppKit.NSApplication.atomicKitTestMainWindow)))
        TestActionWindows.key = key
        TestActionWindows.main = main
        method_exchangeImplementations(keyGetter, testKeyGetter)
        method_exchangeImplementations(mainGetter, testMainGetter)
        defer {
            method_exchangeImplementations(mainGetter, testMainGetter)
            method_exchangeImplementations(keyGetter, testKeyGetter)
            TestActionWindows.key = nil
            TestActionWindows.main = nil
        }
        try #require(key.makeFirstResponder(first))
        try #require(main.makeFirstResponder(mainView))

        let trace = ActionTrace()
        let action = #selector(ActionView.atomicKitChainAction(_:))
        #expect(app.sendAction(action, to: mainView, from: trace))
        let steps: [(String, () -> Void)] = [
            ("first responder", { first.handlesAction = false }),
            ("superview", { parent.handlesAction = false }),
            ("key window", { key.handlesAction = false }),
            ("key delegate", { keyDelegate.handlesAction = false }),
            ("main first responder", { mainView.handlesAction = false }),
            ("main window", { main.handlesAction = false }),
            ("main delegate", { mainDelegate.handlesAction = false }),
            ("application", {}),
        ]
        for (expected, disable) in steps {
            #expect(app.sendAction(action, to: nil, from: trace))
            #expect(trace.hits.last == expected)
            disable()
        }
        #expect(app.sendAction(#selector(ActionAppDelegate.atomicKitDelegateAction(_:)), to: nil, from: trace))
        #expect(trace.hits == ["main first responder"] + steps.map(\.0) + ["application delegate"])
        #expect(!app.sendAction(NSSelectorFromString("atomicKitMissingAction:"), to: nil, from: trace))
        #expect(!app.sendAction(action, to: NSObject(), from: trace))
        #expect(app.tryToPerform(#selector(ActionAppDelegate.atomicKitDelegateAction(_:)), with: trace))
    }

    @Test
    @MainActor
    func nativeMenuValidationUsesTheActionTarget() {
        let target = NativeMenuTarget()
        let menu = AppKit.NSMenu()
        let item = AppKit.NSMenuItem(title: "Save", action: #selector(NativeMenuTarget.atomicKitMenuAction(_:)), keyEquivalent: "")
        item.target = target
        menu.addItem(item)
        menu.update()
        #expect(!item.isEnabled)
        target.allowsAction = true
        menu.update()
        #expect(item.isEnabled)
        menu.autoenablesItems = false
        target.allowsAction = false
        menu.update()
        #expect(item.isEnabled)
    }
}
#endif
