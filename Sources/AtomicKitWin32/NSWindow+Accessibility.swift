// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import AtomicKitPortable
import CAtomicKitWin
import Foundation

/// The elements of accessibility of each window, served to UI Automation: what `setAccessibilityChildren(_:)` gave
/// the content view, flattened in the order UIA numbers them.
@MainActor
package enum Win32Accessibility {
    /// The elements of each window by its HWND; the id of UIA of each is its place plus one (the window is 0).
    package static var trees: [UInt: [NSAccessibilityElement]] = [:]

    /// Puts the tree of UIA of the window up to date with the elements of its content view.
    static func serve(_ window: NSWindow) {
        guard let hwnd = window.hwnd, let content = window.contentView else { return }
        var flat: [(element: NSAccessibilityElement, parent: Int32)] = []
        func add(_ children: [Any]?, parent: Int32) {
            for case let element as NSAccessibilityElement in children ?? [] {
                flat.append((element, parent))
                add(element.accessibilityChildren(), parent: Int32(flat.count))
            }
        }
        add(content.accessibilityChildren(), parent: 0)

        // The texts live until the shim has copied them.
        var texts: [UnsafeMutablePointer<CChar>] = []
        defer { for text in texts { text.deallocate() } }
        func copy(_ string: String) -> UnsafePointer<CChar> {
            let bytes = Array(string.utf8CString)
            let text = UnsafeMutablePointer<CChar>.allocate(capacity: bytes.count)
            text.initialize(from: bytes, count: bytes.count)
            texts.append(text)
            return UnsafePointer(text)
        }
        let root = content.convert(content.bounds, to: nil)
        var nodes = [AtkUiaNode(id: 0, parent: -1, name: copy(window.title), controlType: 50033 /* Pane */,
                                x: Int32(root.minX), y: Int32(root.minY), w: Int32(root.width), h: Int32(root.height),
                                isButton: 0)]
        for (element, parent) in flat {
            let view = element.hostView ?? content
            let rect = view.convert(element.accessibilityFrameInParentSpace(), to: nil)
            let role = element.accessibilityRole(), subrole = element.accessibilitySubrole()
            nodes.append(AtkUiaNode(id: Int32(nodes.count), parent: parent, name: copy(element.accessibilityLabel() ?? ""),
                                    controlType: controlType(role, subrole),
                                    x: Int32(rect.minX), y: Int32(rect.minY), w: Int32(rect.width), h: Int32(rect.height),
                                    isButton: role == .button && subrole == nil ? 1 : 0))
        }
        let key = UInt(bitPattern: hwnd)
        trees[key] = flat.map(\.element)
        WindowsUIA.shared.setTree(hwnd: key, nodes: nodes)
    }

    /// UIA invoked the element with `id`: it does what pressing it does.
    package static func press(hwnd: UInt, id: Int) {
        guard let elements = trees[hwnd], id >= 1, elements.indices.contains(id - 1) else { return }
        _ = elements[id - 1].accessibilityPerformPress()
    }

    /// The ControlType of UIA for each role of AppKit.
    package static func controlType(_ role: NSAccessibility.Role?, _ subrole: NSAccessibility.Subrole?) -> Int32 {
        switch role {
        case .button?: return subrole == .sortButton ? 50020 /* Text */ : 50000 /* Button */
        case .disclosureTriangle?, .colorWell?, .menuButton?, NSAccessibility.Role(rawValue: "AXDateTimeArea")?: return 50000
        case .checkBox?: return 50002
        case .radioButton?: return subrole == .tabButtonSubrole ? 50019 /* TabItem */ : 50002 /* CheckBox */
        case .radioGroup?: return 50026
        case .popUpButton?: return 50003
        case .link?: return 50005
        case .slider?: return 50015
        case .incrementor?: return 50016
        case .textField?, .textArea?: return 50004
        case .staticText?, NSAccessibility.Role(rawValue: "AXHeading")?: return 50020
        case .image?: return 50006
        case .outline?, .list?, .table?, .scrollArea?: return 50008
        case .row?, .cell?: return 50007
        case .tabGroup?: return 50018
        case .splitGroup?, .splitter?: return 50032
        case .progressIndicator?, .busyIndicator?: return 50012
        default: return 50026 /* Group */
        }
    }
}
#endif
