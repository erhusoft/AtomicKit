#if !canImport(AppKit)
import Testing
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif
#if os(Windows)
@testable import AtomicKitWin32
#endif

/// The elements of accessibility go through the API of AppKit: a view holds them with `setAccessibilityChildren(_:)`,
/// their frame is in the view they hang from and pressing them runs `accessibilityPerformPress()`.
@MainActor @Suite(.serialized) struct AccessibilityAppKitAPITests {
    @MainActor private final class Pressable: NSAccessibilityElement {
        var presses = 0
        override func accessibilityPerformPress() -> Bool {
            presses += 1
            return true
        }
    }

    @Test func aViewHoldsItsElementsAndTheyHangFromIt() {
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
        let inner = NSView(frame: NSRect(x: 40, y: 20, width: 200, height: 100))
        content.addSubview(inner)
        let group = NSAccessibilityElement()
        group.setAccessibilityRole(.group)
        group.setAccessibilityParent(inner)
        let button = Pressable()
        button.setAccessibilityRole(.button)
        button.setAccessibilityLabel("Save")
        button.setAccessibilityParent(group)
        button.setAccessibilityFrameInParentSpace(NSRect(x: 10, y: 5, width: 60, height: 24))
        group.setAccessibilityChildren([button])
        inner.setAccessibilityChildren([group])

        #expect(inner.accessibilityChildren()?.count == 1)
        #expect(button.hostView === inner, "the nearest view up its parents")
        #expect(inner.convert(button.accessibilityFrameInParentSpace(), to: nil) == NSRect(x: 50, y: 25, width: 60, height: 24))
        #expect(button.accessibilityPerformPress())
        #expect(button.presses == 1)
    }

    #if os(Windows)
    @Test func rolesOfAppKitAreControlTypesOfUIA() {
        #expect(Win32Accessibility.controlType(.button, nil) == 50000)
        #expect(Win32Accessibility.controlType(.button, .sortButton) == 50020)
        #expect(Win32Accessibility.controlType(.radioButton, .tabButtonSubrole) == 50019)
        #expect(Win32Accessibility.controlType(.checkBox, .switch) == 50002)
        #expect(Win32Accessibility.controlType(.textField, .secureTextField) == 50004)
        #expect(Win32Accessibility.controlType(.outline, nil) == 50008)
        #expect(Win32Accessibility.controlType(nil, nil) == 50026)
    }

    @Test(.enabled(if: Desktop.isPresent)) func theWindowServesTheElementsOfItsContentAndPressesThem() throws {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
        window.contentView = content
        let hwnd = UInt(bitPattern: try #require(window.hwnd))
        let text = NSAccessibilityElement()
        text.setAccessibilityRole(.staticText)
        text.setAccessibilityParent(content)
        let button = Pressable()
        button.setAccessibilityRole(.button)
        button.setAccessibilityParent(content)
        content.setAccessibilityChildren([text, button])

        let served = try #require(Win32Accessibility.trees[hwnd])
        #expect(served.count == 2)
        #expect(served[1] === button)
        Win32Accessibility.press(hwnd: hwnd, id: 2)
        #expect(button.presses == 1)
        Win32Accessibility.press(hwnd: hwnd, id: 9)
        #expect(button.presses == 1, "an id that is not there does nothing")
        window.close()
        #expect(Win32Accessibility.trees[hwnd] == nil, "closing the window lets go of its elements")
    }
    #endif
}
#endif
