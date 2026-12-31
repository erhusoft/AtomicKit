// SPDX-License-Identifier: Apache-2.0
#if !canImport(AppKit)
import Foundation

/// The names of accessibility (`AppKit.NSAccessibility`).
public enum NSAccessibility {
    /// What an element is (`AppKit.NSAccessibility.Role`).
    public struct Role: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        public static let unknown = Role(rawValue: "AXUnknown")
        public static let button = Role(rawValue: "AXButton")
        public static let radioButton = Role(rawValue: "AXRadioButton")
        public static let checkBox = Role(rawValue: "AXCheckBox")
        public static let slider = Role(rawValue: "AXSlider")
        public static let tabGroup = Role(rawValue: "AXTabGroup")
        public static let textField = Role(rawValue: "AXTextField")
        public static let staticText = Role(rawValue: "AXStaticText")
        public static let textArea = Role(rawValue: "AXTextArea")
        public static let scrollArea = Role(rawValue: "AXScrollArea")
        public static let popUpButton = Role(rawValue: "AXPopUpButton")
        public static let menuButton = Role(rawValue: "AXMenuButton")
        public static let table = Role(rawValue: "AXTable")
        public static let application = Role(rawValue: "AXApplication")
        public static let group = Role(rawValue: "AXGroup")
        public static let radioGroup = Role(rawValue: "AXRadioGroup")
        public static let list = Role(rawValue: "AXList")
        public static let image = Role(rawValue: "AXImage")
        public static let window = Role(rawValue: "AXWindow")
        public static let progressIndicator = Role(rawValue: "AXProgressIndicator")
        public static let busyIndicator = Role(rawValue: "AXBusyIndicator")
        public static let incrementor = Role(rawValue: "AXIncrementor")
        public static let colorWell = Role(rawValue: "AXColorWell")
        public static let outline = Role(rawValue: "AXOutline")
        public static let row = Role(rawValue: "AXRow")
        public static let cell = Role(rawValue: "AXCell")
        public static let link = Role(rawValue: "AXLink")
        public static let disclosureTriangle = Role(rawValue: "AXDisclosureTriangle")
        public static let splitGroup = Role(rawValue: "AXSplitGroup")
        public static let splitter = Role(rawValue: "AXSplitter")
    }

    /// What kind of its role an element is (`AppKit.NSAccessibility.Subrole`).
    public struct Subrole: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        public static let `switch` = Subrole(rawValue: "AXSwitch")
        public static let toggle = Subrole(rawValue: "AXToggle")
        public static let secureTextField = Subrole(rawValue: "AXSecureTextField")
        public static let searchField = Subrole(rawValue: "AXSearchField")
        public static let outlineRow = Subrole(rawValue: "AXOutlineRow")
        public static let sortButton = Subrole(rawValue: "AXSortButton")
        public static let tabButtonSubrole = Subrole(rawValue: "AXTabButton")
    }
}

/// An element of accessibility that is not a view, such as a part of what a view draws (`AppKit.NSAccessibilityElement`).
///
/// Its frame is given in the coordinates of the view it hangs from: the nearest view up its parents.
@MainActor @preconcurrency
open class NSAccessibilityElement: NSObject {
    private var role: NSAccessibility.Role?
    private var subrole: NSAccessibility.Subrole?
    private var label: String?
    private var value: Any?
    private var frameInParentSpace: NSRect?
    private var screenFrame = NSRect(x: 0, y: 0, width: 0, height: 0)
    private weak var parent: AnyObject?
    private var children: [Any]?

    public override init() { super.init() }

    /// An element with these values (`AppKit.NSAccessibilityElement.element(withRole:frame:label:parent:)`).
    open class func element(withRole role: NSAccessibility.Role, frame: NSRect, label: String?, parent: Any?) -> Any {
        let element = NSAccessibilityElement()
        element.setAccessibilityRole(role)
        element.setAccessibilityFrame(frame)
        element.setAccessibilityLabel(label)
        element.setAccessibilityParent(parent)
        return element
    }

    open func accessibilityRole() -> NSAccessibility.Role? { role }
    open func setAccessibilityRole(_ role: NSAccessibility.Role?) { self.role = role }
    open func accessibilitySubrole() -> NSAccessibility.Subrole? { subrole }
    open func setAccessibilitySubrole(_ subrole: NSAccessibility.Subrole?) { self.subrole = subrole }
    open func accessibilityLabel() -> String? { label }
    open func setAccessibilityLabel(_ label: String?) { self.label = label }
    open func accessibilityValue() -> Any? { value }
    open func setAccessibilityValue(_ value: Any?) { self.value = value }
    open func accessibilityParent() -> Any? { parent }
    open func setAccessibilityParent(_ parent: Any?) { self.parent = parent as AnyObject? }
    open func accessibilityChildren() -> [Any]? { children }
    open func setAccessibilityChildren(_ children: [Any]?) { self.children = children }

    /// Where it is in the view it hangs from.
    open func accessibilityFrameInParentSpace() -> NSRect {
        frameInParentSpace ?? NSRect(x: 0, y: 0, width: 0, height: 0)
    }
    open func setAccessibilityFrameInParentSpace(_ frame: NSRect) { frameInParentSpace = frame }

    /// Where it is on the screen: from its frame in the view it hangs from, when it has one.
    open func accessibilityFrame() -> NSRect {
        guard let frameInParentSpace, let view = hostView, let window = view.window else { return screenFrame }
        return window.convertToScreen(view.convert(frameInParentSpace, to: nil))
    }
    open func setAccessibilityFrame(_ frame: NSRect) { screenFrame = frame }

    /// Does what pressing it does: returns whether it did something.
    open func accessibilityPerformPress() -> Bool { false }

    /// The view it hangs from: the nearest one up its parents.
    package var hostView: NSView? {
        var current: AnyObject? = parent
        while let next = current {
            if let view = next as? NSView { return view }
            current = (next as? NSAccessibilityElement)?.parent
        }
        return nil
    }
}
#endif
