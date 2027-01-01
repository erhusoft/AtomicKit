#if !canImport(AppKit)
import Testing
import Dispatch
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

@MainActor
struct WindowsActionIntegrationTests {
    @Test func windowRoutesButtonClicksThroughTheFirstResponder() {
        let app = NSApplication.shared
        let previousMain = app.mainWindow
        let previousKey = app.keyWindow
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200))
        window.backend = HeadlessWindowBackend()
        defer {
            window.close()
            app.mainWindow = previousMain
            previousKey?.makeKey()
            app.mainWindow = previousMain
        }

        let root = NSView()
        let container = NSView(frame: NSRect(x: 10, y: 10, width: 100, height: 100))
        let button = NSButton(title: "Save", target: nil, action: Selector("save:"))
        button.frame = NSRect(x: 10, y: 10, width: 50, height: 50)
        container.addSubview(button)
        root.addSubview(container)
        window.contentView = root
        window.makeKeyAndOrderFront(nil)

        let selector = Selector("save:")
        var clicks = 0
        app.registerAction(selector, on: container) { _, sender in
            #expect(sender as? NSButton === button)
            clicks += 1
        }

        let windowPoint = NSPoint(x: 25, y: root.frame.origin.y + 25)
        window.sendEvent(NSEvent(type: .leftMouseDown, location: windowPoint))
        window.sendEvent(NSEvent(type: .leftMouseUp, location: windowPoint))
        #expect(window.firstResponder === button)
        #expect(clicks == 1)
        #expect(button.tryToPerform(selector, with: button))
        #expect(clicks == 2)

        window.sendEvent(NSEvent(type: .leftMouseDown, location: windowPoint))
        window.sendEvent(NSEvent(type: .leftMouseUp, location: .zero))
        #expect(clicks == 2)

        button.onAction = { sender in
            #expect(sender === button)
            clicks += 10
        }
        button.performClick(nil)
        #expect(clicks == 12)
        button.isEnabled = false
        button.performClick(nil)
        #expect(clicks == 12)
        app.unregisterAction(selector, from: container)
    }

    @Test func menuUpdatesAndDispatchesToTheValidatedTarget() {
        final class Target: NSMenuItemValidation, NSUserInterfaceValidations {
            var enabled = false
            var validationCalls = 0

            func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
                validationCalls += 1
                return enabled
            }

            func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
                Issue.record("Menu-specific validation has precedence")
                return false
            }
        }

        let app = NSApplication.shared
        let action = Selector("save:")
        let target = Target()
        let item = NSMenuItem(title: "Save", action: action, keyEquivalent: "")
        item.target = target
        let menu = NSMenu()
        menu.addItem(item)
        let missing = NSMenuItem(title: "Missing", action: Selector("missing:"), keyEquivalent: "")
        missing.target = target
        menu.addItem(missing)
        let closure = NSMenuItem(title: "Local") {}
        menu.addItem(closure)

        var received: NSMenuItem?
        app.registerAction(action, on: target) { _, sender in received = sender as? NSMenuItem }
        defer { app.unregisterAction(action, from: target) }

        menu.update()
        #expect(!item.isEnabled)
        #expect(!missing.isEnabled)
        #expect(closure.isEnabled)
        menu.performActionForItem(at: 0)
        #expect(received == nil)

        target.enabled = true
        menu.update()
        #expect(item.isEnabled)
        menu.performActionForItem(at: 0)
        #expect(received === item)

        menu.autoenablesItems = false
        target.enabled = false
        menu.update()
        #expect(item.isEnabled)
        #expect(target.validationCalls == 2)
    }

    @Test func gestureSendsRecognizedStatesToItsTarget() async {
        final class Target {}
        let target = Target()
        let selector = Selector("pressed:")
        let recognizer = NSPressGestureRecognizer(target: target, action: selector)
        let view = NSView()
        view.addGestureRecognizer(recognizer)
        #expect(recognizer.view === view)
        var delivered: [NSGestureRecognizer.State] = []
        NSApp.registerAction(selector, on: target) { _, sender in
            guard let gesture = sender as? NSGestureRecognizer else {
                Issue.record("Expected the recognizer as the sender")
                return
            }
            delivered.append(gesture.state)
        }
        recognizer.state = .began
        recognizer.state = .changed
        recognizer.state = .cancelled
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }
        #expect(delivered == [.began, .changed, .cancelled])
        #expect(recognizer.state == .possible)
        NSApp.unregisterAction(selector, from: target)
    }
}
#endif
