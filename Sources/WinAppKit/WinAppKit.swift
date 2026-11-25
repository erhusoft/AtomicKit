#if canImport(Darwin)
import Foundation
@_exported import struct Foundation.NSRect
@_exported import struct Foundation.NSPoint
@_exported import struct Foundation.NSSize
@_exported import AppKit
import WinCoreGraphics

private struct WindowRenderTargetKey {
    @MainActor static var key: UInt8 = 0
}

extension AppKit.NSWindow {
    /// Associated Direct2D Render Target Backend for hardware acceleration.
    public var renderTarget: (any D2DRenderTargetBackend)? {
        get {
            objc_getAssociatedObject(self, &WindowRenderTargetKey.key) as? (any D2DRenderTargetBackend)
        }
        set {
            objc_setAssociatedObject(self, &WindowRenderTargetKey.key, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }
}
#else
import Foundation
@_exported import WinCoreGraphics
@_exported import WinCoreText
#if canImport(WinSDK)
import WinSDK
#endif

public typealias NSRect = WinCoreGraphics.CGRect
public typealias NSPoint = WinCoreGraphics.CGPoint
public typealias NSSize = WinCoreGraphics.CGSize

public typealias TimeInterval = Foundation.TimeInterval

// MARK: - Event Types & Modifiers

/// The type of an event (`AppKit.NSEvent.EventType`).
public enum NSEventType: UInt, Sendable {
    case leftMouseDown = 1       // WM_LBUTTONDOWN
    case leftMouseUp = 2         // WM_LBUTTONUP
    case rightMouseDown = 3      // WM_RBUTTONDOWN
    case rightMouseUp = 4        // WM_RBUTTONUP
    case mouseMoved = 5          // WM_MOUSEMOVE
    case leftMouseDragged = 6
    case rightMouseDragged = 7
    case mouseEntered = 8
    case mouseExited = 9
    case keyDown = 10            // WM_KEYDOWN
    case keyUp = 11              // WM_KEYUP
    case flagsChanged = 12
    case scrollWheel = 22        // WM_MOUSEWHEEL
    case otherMouseDown = 25
    case otherMouseUp = 26
    case otherMouseDragged = 27
}

/// Modifier keys pressed during an event (`AppKit.NSEvent.ModifierFlags`).
public struct NSEventModifierFlags: OptionSet, Sendable {
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    public static let capsLock = NSEventModifierFlags(rawValue: 1 << 16)
    public static let shift = NSEventModifierFlags(rawValue: 1 << 17)
    public static let control = NSEventModifierFlags(rawValue: 1 << 18)
    public static let option = NSEventModifierFlags(rawValue: 1 << 19)
    public static let command = NSEventModifierFlags(rawValue: 1 << 20)
    public static let numericPad = NSEventModifierFlags(rawValue: 1 << 21)
}

/// An object that represents user input like mouse clicks, mouse movement, and keyboard strokes (`AppKit.NSEvent`).
public final class NSEvent: @unchecked Sendable {
    public let type: NSEventType
    public let locationInWindow: NSPoint
    public let modifierFlags: NSEventModifierFlags
    public let timestamp: TimeInterval
    public let windowNumber: Int
    public let characters: String?
    public let keyCode: UInt16
    public let deltaX: Double
    public let deltaY: Double

    public init(
        type: NSEventType,
        location: NSPoint,
        modifierFlags: NSEventModifierFlags = [],
        timestamp: TimeInterval = 0,
        windowNumber: Int = 0,
        characters: String? = nil,
        keyCode: UInt16 = 0,
        deltaX: Double = 0,
        deltaY: Double = 0
    ) {
        self.type = type
        self.locationInWindow = location
        self.modifierFlags = modifierFlags
        self.timestamp = timestamp
        self.windowNumber = windowNumber
        self.characters = characters
        self.keyCode = keyCode
        self.deltaX = deltaX
        self.deltaY = deltaY
    }
}

// MARK: - Window Styles & Configuration

/// Options that determine a window's style and appearance (`AppKit.NSWindow.StyleMask`).
public struct NSWindowStyleMask: OptionSet, Sendable {
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    public static let borderless = NSWindowStyleMask([])
    public static let titled = NSWindowStyleMask(rawValue: 1 << 0)
    public static let closable = NSWindowStyleMask(rawValue: 1 << 1)
    public static let miniaturizable = NSWindowStyleMask(rawValue: 1 << 2)
    public static let resizable = NSWindowStyleMask(rawValue: 1 << 3)
    public static let fullSizeContentView = NSWindowStyleMask(rawValue: 1 << 15)
}

/// Hit-test results for custom window chrome arbitration (`WM_NCHITTEST`).
public enum NSWindowHitTestResult: Int32, Sendable {
    case client = 1          // HTCLIENT
    case caption = 2         // HTCAPTION (Draggable area / title bar)
    case closeButton = 20    // HTCLOSE
    case minButton = 8       // HTMINBUTTON
    case maxButton = 9       // HTMAXBUTTON
    case left = 10           // HTLEFT
    case right = 11          // HTRIGHT
    case top = 12            // HTTOP
    case topLeft = 13        // HTTOPLEFT
    case topRight = 14       // HTTOPRIGHT
    case bottom = 15         // HTBOTTOM
    case bottomLeft = 16     // HTBOTTOMLEFT
    case bottomRight = 17    // HTBOTTOMRIGHT
}

/// Constants that specify how a window buffers its drawing (`AppKit.NSWindow.BackingStoreType`).
public enum NSBackingStoreType: UInt, Sendable {
    case retained = 0
    case nonretained = 1
    case buffered = 2
}

// MARK: - Color

/// A color representation in the display system (`AppKit.NSColor`).
public struct NSColor: Equatable, Hashable, Sendable {
    public let cgColor: CGColor

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1.0) {
        self.cgColor = CGColor(red: red, green: green, blue: blue, alpha: alpha)
    }

    public static let black = NSColor(red: 0, green: 0, blue: 0)
    public static let white = NSColor(red: 1, green: 1, blue: 1)
    public static let clear = NSColor(red: 0, green: 0, blue: 0, alpha: 0)
    public static let windowBackgroundColor = NSColor(red: 0.95, green: 0.95, blue: 0.95)
    public static let controlAccentColor = NSColor(red: 0.0, green: 0.48, blue: 1.0)
    public static let labelColor = NSColor(red: 0.1, green: 0.1, blue: 0.1)
    public static let secondaryLabelColor = NSColor(red: 0.45, green: 0.45, blue: 0.45)
}

// MARK: - Responder & Event Handling Pipeline

/// Base responder for handling user events (`AppKit.NSResponder`).
@MainActor
open class NSResponder {
    public var nextResponder: NSResponder?

    public init() {}

    open func mouseDown(with event: NSEvent) {
        nextResponder?.mouseDown(with: event)
    }

    open func mouseUp(with event: NSEvent) {
        nextResponder?.mouseUp(with: event)
    }

    open func mouseMoved(with event: NSEvent) {
        nextResponder?.mouseMoved(with: event)
    }

    open func mouseDragged(with event: NSEvent) {
        nextResponder?.mouseDragged(with: event)
    }

    open func scrollWheel(with event: NSEvent) {
        nextResponder?.scrollWheel(with: event)
    }

    open func keyDown(with event: NSEvent) {
        nextResponder?.keyDown(with: event)
    }

    open func keyUp(with event: NSEvent) {
        nextResponder?.keyUp(with: event)
    }
}

/// A view element inside a window hierarchy (`AppKit.NSView`).
open class NSView: NSResponder {
    public var frame: NSRect {
        didSet {
            if frame.size != oldValue.size {
                layout()
            }
        }
    }
    public var bounds: NSRect { NSRect(origin: .zero, size: frame.size) }
    public var subviews: [NSView] = []
    public weak var window: NSWindow?

    public init(frame: NSRect) {
        self.frame = frame
        super.init()
    }

    /// Performs layout pass of this view and subviews (`AppKit.NSView.layout`).
    open func layout() {}

    open func draw(_ dirtyRect: NSRect) {}

    open func addSubview(_ view: NSView) {
        subviews.append(view)
        view.window = self.window
        view.nextResponder = self
        view.viewDidMoveToWindow()
    }

    /// Marks the view as needing display, requesting a window redraw (`AppKit.NSView.needsDisplay`).
    open var needsDisplay: Bool {
        get { false }
        set {
            if newValue {
                #if canImport(WinSDK)
                if let hwnd = window?.hwnd {
                    InvalidateRect(hwnd, nil, false)
                }
                #endif
            }
        }
    }

    /// Converts a point from window coordinates to view local coordinates.
    open func convert(_ point: NSPoint, from view: NSView?) -> NSPoint {
        NSPoint(x: point.x - frame.origin.x, y: point.y - frame.origin.y)
    }

    /// Informs the view that its window changed (`AppKit.NSView.viewDidMoveToWindow`).
    open func viewDidMoveToWindow() {}

    /// Informs the view that it was added to a superview (`AppKit.NSView.viewDidMoveToSuperview`).
    open func viewDidMoveToSuperview() {}
}

// MARK: - Window & Win32 HWND Backing

public enum TitleVisibility: Sendable {
    case visible
    case hidden
}

/// A window surface backed by an `HWND` in Win32 (`AppKit.NSWindow`).
open class NSWindow: NSResponder {
    public var frame: NSRect
    public var title: String = ""
    public var isVisible: Bool = false
    public var styleMask: NSWindowStyleMask
    public var backingType: NSBackingStoreType
    
    public var titlebarAppearsTransparent: Bool = false
    public var titleVisibility: TitleVisibility = .visible

    /// Tracks whether the mouse is hovering over the window traffic light buttons.
    public var isTrafficLightHovered: Bool = false

    #if canImport(WinSDK)
    public private(set) var hwnd: HWND?
    #endif

    /// Associated Direct2D Render Target Backend for hardware acceleration.
    public var renderTarget: (any D2DRenderTargetBackend)?

    public var contentView: NSView? {
        didSet {
            contentView?.window = self
            contentView?.nextResponder = self
            if styleMask.contains(.fullSizeContentView) {
                let titlebarOffset: Double = 38.0
                let contentHeight = max(0.0, frame.size.height - titlebarOffset)
                contentView?.frame = NSRect(x: 0, y: titlebarOffset, width: frame.size.width, height: contentHeight)
            } else {
                contentView?.frame = NSRect(x: 0, y: 0, width: frame.size.width, height: frame.size.height)
            }
            contentView?.viewDidMoveToWindow()
        }
    }

    public init(
        contentRect: NSRect,
        styleMask: NSWindowStyleMask = [.titled, .closable, .resizable, .fullSizeContentView],
        backing: NSBackingStoreType = .buffered,
        defer flag: Bool = false
    ) {
        self.frame = contentRect
        self.styleMask = styleMask
        self.backingType = backing
        super.init()
        NSApplication.shared.windows.append(self)
        #if canImport(WinSDK)
        createNativeWindow()
        #endif
    }

    open func makeKeyAndOrderFront(_ sender: Any?) {
        self.isVisible = true
        #if canImport(WinSDK)
        if let hwnd {
            if styleMask.contains(.fullSizeContentView) {
                SetWindowPos(hwnd, nil, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED))
            }
            ShowWindow(hwnd, SW_SHOW)
            SetForegroundWindow(hwnd)
        }
        #endif
    }

    open func orderOut(_ sender: Any?) {
        self.isVisible = false
        #if canImport(WinSDK)
        if let hwnd {
            ShowWindow(hwnd, SW_HIDE)
        }
        #endif
    }

    open func miniaturize(_ sender: Any?) {
        #if canImport(WinSDK)
        if let hwnd {
            ShowWindow(hwnd, SW_MINIMIZE)
        }
        #endif
    }

    open func zoom(_ sender: Any?) {
        #if canImport(WinSDK)
        if let hwnd {
            if IsZoomed(hwnd) {
                ShowWindow(hwnd, SW_RESTORE)
            } else {
                ShowWindow(hwnd, SW_MAXIMIZE)
            }
        }
        #endif
    }

    open func close() {
        self.orderOut(nil)
        #if canImport(WinSDK)
        if let hwnd {
            self.hwnd = nil
            DestroyWindow(hwnd)
        }
        #endif
    }

    /// Evaluates the hit-test result for custom chrome arbitration using window client coordinates.
    open func hitTest(clientPoint: NSPoint) -> NSWindowHitTestResult {
        let resizeBorderWidth: Double = 8.0
        let titlebarHeight: Double = 38.0

        let localX = clientPoint.x
        let localY = clientPoint.y

        let isMaximized: Bool
        #if canImport(WinSDK)
        if let hwnd {
            isMaximized = IsZoomed(hwnd)
        } else {
            isMaximized = false
        }
        #else
        isMaximized = false
        #endif

        if !isMaximized {
            // Check resize borders around client bounds only when not maximized
            let isLeft = localX < resizeBorderWidth
            let isRight = localX >= frame.size.width - resizeBorderWidth
            let isTop = localY < resizeBorderWidth
            let isBottom = localY >= frame.size.height - resizeBorderWidth

            if isTop && isLeft { return .topLeft }
            if isTop && isRight { return .topRight }
            if isBottom && isLeft { return .bottomLeft }
            if isBottom && isRight { return .bottomRight }
            if isLeft { return .left }
            if isRight { return .right }
            if isTop { return .top }
            if isBottom { return .bottom }
        }

        if localY <= titlebarHeight {
            // Check traffic light buttons (Close: 12..26, Min: 32..46, Zoom: 52..66; Y: 12..26)
            let btnTop = 12.0
            let btnBottom = 26.0
            if localY >= btnTop && localY <= btnBottom {
                if localX >= 12.0 && localX <= 26.0 {
                    return .client
                } else if localX >= 32.0 && localX <= 46.0 {
                    return .client
                } else if localX >= 52.0 && localX <= 66.0 {
                    return .client
                }
            }
            return .caption
        }

        return .client
    }

    /// Backwards-compatible overload taking screen coordinates.
    open func hitTest(screenPoint: NSPoint) -> NSWindowHitTestResult {
        let clientPoint = NSPoint(x: screenPoint.x - frame.origin.x, y: screenPoint.y - frame.origin.y)
        return hitTest(clientPoint: clientPoint)
    }

    /// Dispatches an event into the view responder chain.
    open func sendEvent(_ event: NSEvent) {
        guard let contentView else { return }
        // Convert event location from window space to contentView local space
        let localPoint = contentView.convert(event.locationInWindow, from: nil)
        let localEvent = NSEvent(
            type: event.type,
            location: localPoint,
            modifierFlags: event.modifierFlags,
            timestamp: event.timestamp,
            windowNumber: event.windowNumber,
            characters: event.characters,
            keyCode: event.keyCode,
            deltaX: event.deltaX,
            deltaY: event.deltaY
        )

        switch event.type {
        case .leftMouseDown:
            contentView.mouseDown(with: localEvent)
        case .leftMouseUp:
            contentView.mouseUp(with: localEvent)
        case .mouseMoved, .leftMouseDragged:
            contentView.mouseMoved(with: localEvent)
        case .scrollWheel:
            contentView.scrollWheel(with: localEvent)
        case .keyDown:
            contentView.keyDown(with: localEvent)
        case .keyUp:
            contentView.keyUp(with: localEvent)
        default:
            break
        }
    }

    #if canImport(WinSDK)
    @MainActor private static var isClassRegistered: Bool = false

    @MainActor
    private static func registerWindowClassIfNeeded(hInstance: HINSTANCE?) {
        guard !isClassRegistered else { return }
        let className = "SAGCustomChromeWindowHostClass"
        className.withCString(encodedAs: UTF16.self) { classPtr in
            var wc = WNDCLASSEXW()
            wc.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            wc.style = UINT(CS_HREDRAW | CS_VREDRAW)
            wc.lpfnWndProc = { (hwnd, uMsg, wParam, lParam) -> LRESULT in
                return NSWindow.handleWin32Message(hwnd: hwnd, uMsg: uMsg, wParam: wParam, lParam: lParam)
            }
            wc.hInstance = hInstance
            wc.hCursor = LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: 32512)) // IDC_ARROW
            wc.lpszClassName = classPtr
            _ = RegisterClassExW(&wc)
        }
        isClassRegistered = true
    }

    private static func handleWin32Message(hwnd: HWND?, uMsg: UINT, wParam: WPARAM, lParam: LPARAM) -> LRESULT {
        guard let hwnd else { return DefWindowProcW(nil, uMsg, wParam, lParam) }
        
        let ptr = GetWindowLongPtrW(hwnd, GWLP_USERDATA)
        guard ptr != 0 else {
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)
        }
        let window = Unmanaged<NSWindow>.fromOpaque(UnsafeRawPointer(bitPattern: Int(ptr))!).takeUnretainedValue()

        switch uMsg {
        #if canImport(WinSDK)
        case UINT(WM_GETMINMAXINFO):
            if window.styleMask.contains(.fullSizeContentView) {
                let pMMI = UnsafeMutablePointer<MINMAXINFO>(bitPattern: Int(lParam))
                if let pMMI {
                    let hMonitor = MonitorFromWindow(hwnd, DWORD(MONITOR_DEFAULTTONEAREST))
                    var mi = MONITORINFO()
                    mi.cbSize = DWORD(MemoryLayout<MONITORINFO>.size)
                    if GetMonitorInfoW(hMonitor, &mi) {
                        pMMI.pointee.ptMaxPosition.x = mi.rcWork.left - mi.rcMonitor.left
                        pMMI.pointee.ptMaxPosition.y = mi.rcWork.top - mi.rcMonitor.top
                        pMMI.pointee.ptMaxSize.x = mi.rcWork.right - mi.rcWork.left
                        pMMI.pointee.ptMaxSize.y = mi.rcWork.bottom - mi.rcWork.top
                        return 0
                    }
                }
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)
        #endif

        case UINT(WM_ERASEBKGND):
            // Returning 1 informs Windows that the background is completely handled by our Direct2D engine
            return 1

        case UINT(WM_NCCALCSIZE):
            // Returning 0 removes the native title bar completely while keeping Aero Snap and shadows
            if window.styleMask.contains(.fullSizeContentView) {
                return 0
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_NCHITTEST):
            if window.styleMask.contains(.fullSizeContentView) {
                let screenX = Int32(Int16(truncatingIfNeeded: lParam & 0xFFFF))
                let screenY = Int32(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))
                #if canImport(WinSDK)
                var pt = POINT(x: screenX, y: screenY)
                ScreenToClient(hwnd, &pt)
                let clientPoint = NSPoint(x: Double(pt.x), y: Double(pt.y))
                #else
                let clientPoint = NSPoint(x: Double(screenX) - window.frame.origin.x, y: Double(screenY) - window.frame.origin.y)
                #endif

                // Si el cursor está sobre la zona de los semáforos, SIEMPRE devolver HTCLIENT para que lleguen los clicks normales
                if clientPoint.y <= 38.0 && clientPoint.x <= 72.0 {
                    return LRESULT(HTCLIENT)
                }

                let hit = window.hitTest(clientPoint: clientPoint)
                switch hit {
                case .caption: return LRESULT(HTCAPTION)
                case .closeButton: return LRESULT(HTCLIENT)
                case .minButton: return LRESULT(HTCLIENT)
                case .maxButton: return LRESULT(HTCLIENT)
                case .left: return LRESULT(HTLEFT)
                case .right: return LRESULT(HTRIGHT)
                case .top: return LRESULT(HTTOP)
                case .bottom: return LRESULT(HTBOTTOM)
                case .topLeft: return LRESULT(HTTOPLEFT)
                case .topRight: return LRESULT(HTTOPRIGHT)
                case .bottomLeft: return LRESULT(HTBOTTOMLEFT)
                case .bottomRight: return LRESULT(HTBOTTOMRIGHT)
                case .client: return LRESULT(HTCLIENT)
                }
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_NCLBUTTONDBLCLK):
            if wParam == WPARAM(HTCAPTION) {
                window.zoom(nil)
                return 0
            }
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)

        case UINT(WM_LBUTTONDBLCLK):
            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))
            // Si el doble click es en la barra de título (pero fuera de los semáforos), alternar zoom/maximizar
            if y <= 38.0 && x > 72.0 {
                window.zoom(nil)
                return 0
            }
            let event = NSEvent(type: .leftMouseDown, location: NSPoint(x: x, y: y))
            window.sendEvent(event)
            return 0

        case UINT(WM_LBUTTONDOWN):
            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))

            // Check if clicking on macOS traffic light buttons (Y: 12..26, Diameter: 14)
            if y >= 12.0 && y <= 26.0 {
                if x >= 12.0 && x <= 26.0 {
                    window.close()
                    return 0
                } else if x >= 32.0 && x <= 46.0 {
                    window.miniaturize(nil)
                    return 0
                } else if x >= 52.0 && x <= 66.0 {
                    window.zoom(nil)
                    return 0
                }
            }

            let event = NSEvent(type: .leftMouseDown, location: NSPoint(x: x, y: y))
            window.sendEvent(event)
            return 0

        case UINT(WM_LBUTTONUP):
            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))
            let event = NSEvent(type: .leftMouseUp, location: NSPoint(x: x, y: y))
            window.sendEvent(event)
            return 0

        case UINT(WM_MOUSEMOVE):
            let x = Double(Int16(truncatingIfNeeded: lParam & 0xFFFF))
            let y = Double(Int16(truncatingIfNeeded: (lParam >> 16) & 0xFFFF))

            // Check traffic light hover area: Y: 0..38, X: 0..72
            let wasHovered = window.isTrafficLightHovered
            let isHovered = (y <= 38.0 && x <= 72.0 && x >= 8.0)
            if wasHovered != isHovered {
                window.isTrafficLightHovered = isHovered
                #if canImport(WinSDK)
                InvalidateRect(hwnd, nil, false)
                #endif
            }

            let isDragging = (wParam & WPARAM(MK_LBUTTON)) != 0
            let event = NSEvent(
                type: isDragging ? .leftMouseDragged : .mouseMoved,
                location: NSPoint(x: x, y: y)
            )
            window.sendEvent(event)
            return 0

        case UINT(WM_MOUSEWHEEL):
            let delta = Double(Int16(truncatingIfNeeded: (wParam >> 16) & 0xFFFF)) / 120.0
            let event = NSEvent(
                type: .scrollWheel,
                location: .zero,
                deltaY: delta
            )
            window.sendEvent(event)
            return 0

        case UINT(WM_KEYDOWN):
            let event = NSEvent(type: .keyDown, location: .zero, keyCode: UInt16(wParam))
            window.sendEvent(event)
            return 0

        case UINT(WM_CHAR):
            if let scalar = UnicodeScalar(UInt32(wParam)) {
                let charStr = String(Character(scalar))
                let event = NSEvent(type: .keyDown, location: .zero, characters: charStr, keyCode: UInt16(wParam))
                window.sendEvent(event)
            }
            return 0

        case UINT(WM_KEYUP):
            let event = NSEvent(type: .keyUp, location: .zero, keyCode: UInt16(wParam))
            window.sendEvent(event)
            return 0

        case UINT(WM_SIZE):
            let newWidth = Double(lParam & 0xFFFF)
            let newHeight = Double((lParam >> 16) & 0xFFFF)
            // If window is minimized (wParam == SIZE_MINIMIZED, or size is 0), do not resize render target to 0
            if wParam == 1 /* SIZE_MINIMIZED */ || newWidth <= 0 || newHeight <= 0 {
                return 0
            }
            window.frame = NSRect(x: window.frame.origin.x, y: window.frame.origin.y, width: newWidth, height: newHeight)
            let titlebarOffset: Double = window.styleMask.contains(.fullSizeContentView) ? 38.0 : 0.0
            let contentHeight = max(0.0, newHeight - titlebarOffset)
            window.contentView?.frame = NSRect(x: 0, y: titlebarOffset, width: newWidth, height: contentHeight)
            window.contentView?.layout()
            #if canImport(WinSDK)
            if let rt = window.renderTarget {
                rt.resize(size: NSSize(width: newWidth, height: newHeight))
            } else {
                window.renderTarget = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: NSSize(width: newWidth, height: newHeight))
            }
            #else
            window.renderTarget?.resize(size: NSSize(width: newWidth, height: newHeight))
            #endif
            InvalidateRect(hwnd, nil, false)
            return 0

        case UINT(WM_ENTERSIZEMOVE):
            return 0

        case UINT(WM_EXITSIZEMOVE):
            #if canImport(WinSDK)
            ReleaseCapture()
            InvalidateRect(hwnd, nil, false)
            #endif
            return 0

        case UINT(WM_PAINT):
            #if canImport(WinSDK)
            if IsIconic(hwnd) {
                var ps = PAINTSTRUCT()
                BeginPaint(hwnd, &ps)
                EndPaint(hwnd, &ps)
                return 0
            }
            #endif
            var ps = PAINTSTRUCT()
            let hdc = BeginPaint(hwnd, &ps)
            let dirtyRect = NSRect(
                x: Double(ps.rcPaint.left),
                y: Double(ps.rcPaint.top),
                width: Double(ps.rcPaint.right - ps.rcPaint.left),
                height: Double(ps.rcPaint.bottom - ps.rcPaint.top)
            )
            // Direct2D BeginDraw cycle
            if let rt = window.renderTarget {
                rt.beginDraw()
                // Clear background to white by default to avoid transparency/black rendering
                rt.clear(color: CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0))
                
                // Draw user hosted content
                window.contentView?.draw(dirtyRect)

                // Draw native macOS titlebar chrome overlay if window has standard titled/closable chrome
                if window.styleMask.contains(.fullSizeContentView) || window.styleMask.contains(.titled) {
                    let titlebarHeight: Double = 38.0
                    let windowWidth = window.frame.size.width
                    let titlebarBounds = WinCoreGraphics.CGRect(x: 0, y: 0, width: windowWidth, height: titlebarHeight)

                    let cgContext = CGContext(bounds: WinCoreGraphics.CGRect(x: 0, y: 0, width: windowWidth, height: window.frame.size.height), renderTarget: rt)

                    // 1. Titlebar background: macOS subtle translucent gray (0.96)
                    cgContext.setFillColor(CGColor(red: 0.96, green: 0.96, blue: 0.96, alpha: 1.0))
                    cgContext.fill(titlebarBounds)

                    // 2. Titlebar bottom divider line (1 pt, 0.85)
                    cgContext.setFillColor(CGColor(red: 0.85, green: 0.85, blue: 0.85, alpha: 1.0))
                    cgContext.fill(WinCoreGraphics.CGRect(x: 0, y: titlebarHeight - 1.0, width: windowWidth, height: 1.0))

                    // 3. Traffic lights buttons (macOS native coordinates: radius = 7, diameter = 14)
                    let btnY: Double = 12.0
                    let btnDiameter: Double = 14.0

                    // Close (Red: RGB(255, 95, 87))
                    cgContext.setFillColor(CGColor(red: 1.0, green: 0.37, blue: 0.34, alpha: 1.0))
                    cgContext.fillEllipse(in: WinCoreGraphics.CGRect(x: 12.0, y: btnY, width: btnDiameter, height: btnDiameter))

                    // Minimize (Yellow: RGB(254, 188, 46))
                    cgContext.setFillColor(CGColor(red: 0.99, green: 0.74, blue: 0.18, alpha: 1.0))
                    cgContext.fillEllipse(in: WinCoreGraphics.CGRect(x: 32.0, y: btnY, width: btnDiameter, height: btnDiameter))

                    // Zoom / Maximize (Green: RGB(40, 201, 64))
                    cgContext.setFillColor(CGColor(red: 0.16, green: 0.79, blue: 0.25, alpha: 1.0))
                    cgContext.fillEllipse(in: WinCoreGraphics.CGRect(x: 52.0, y: btnY, width: btnDiameter, height: btnDiameter))

                    // Hover Glyphs (Vector geometry inside traffic light buttons when hovered)
                    if window.isTrafficLightHovered {
                        // 1. Close glyph (✕): dark red / brown stroke
                        cgContext.setFillColor(CGColor(red: 0.35, green: 0.05, blue: 0.05, alpha: 0.85))
                        // Draw diagonal 'X' with two thin centered rects or pixel lines
                        cgContext.fill(WinCoreGraphics.CGRect(x: 15.0, y: btnY + 3.0, width: 2.0, height: 2.0))
                        cgContext.fill(WinCoreGraphics.CGRect(x: 21.0, y: btnY + 3.0, width: 2.0, height: 2.0))
                        cgContext.fill(WinCoreGraphics.CGRect(x: 17.0, y: btnY + 5.0, width: 4.0, height: 4.0))
                        cgContext.fill(WinCoreGraphics.CGRect(x: 15.0, y: btnY + 9.0, width: 2.0, height: 2.0))
                        cgContext.fill(WinCoreGraphics.CGRect(x: 21.0, y: btnY + 9.0, width: 2.0, height: 2.0))

                        // 2. Minimize glyph (−): dark yellow / brown horizontal bar
                        cgContext.setFillColor(CGColor(red: 0.38, green: 0.25, blue: 0.05, alpha: 0.85))
                        cgContext.fill(WinCoreGraphics.CGRect(x: 35.0, y: btnY + 6.0, width: 8.0, height: 2.0))

                        // 3. Zoom glyph (⤢): dark green diagonal opposite triangles
                        cgContext.setFillColor(CGColor(red: 0.05, green: 0.35, blue: 0.10, alpha: 0.85))
                        cgContext.fill(WinCoreGraphics.CGRect(x: 55.0, y: btnY + 8.0, width: 4.0, height: 3.0))
                        cgContext.fill(WinCoreGraphics.CGRect(x: 59.0, y: btnY + 3.0, width: 4.0, height: 3.0))
                        cgContext.fill(WinCoreGraphics.CGRect(x: 57.0, y: btnY + 5.0, width: 4.0, height: 4.0))
                    }

                    // 4. Centered Title Text (DirectWrite Segoe UI Variable / SF Pro Display)
                    if !window.title.isEmpty && window.titleVisibility == .visible {
                        cgContext.setFillColor(CGColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0))
                        let titleFont = CTFont(name: "Segoe UI Variable Display", size: 13.0)
                        let line = CTLine(text: window.title, font: titleFont)
                        let textX = max(76.0, (windowWidth - 200.0) / 2.0)
                        line.draw(in: cgContext, at: WinCoreGraphics.CGPoint(x: textX, y: 11.0))
                    }

                    cgContext.flush()
                }

                // Direct2D EndDraw cycle & buffer presentation
                let success = rt.endDraw()
                #if canImport(WinSDK)
                if !success {
                    // Render target lost or failed, recreate on next frame
                    let currentSize = NSSize(width: window.frame.size.width, height: window.frame.size.height)
                    if currentSize.width > 0 && currentSize.height > 0 {
                        window.renderTarget = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: currentSize)
                    }
                }
                #endif
            }
            EndPaint(hwnd, &ps)
            return 0

        case UINT(WM_CLOSE):
            window.close()
            return 0

        case UINT(WM_DESTROY):
            window.renderTarget = nil
            SetWindowLongPtrW(hwnd, GWLP_USERDATA, 0)
            #if canImport(WinSDK)
            NSApplication.shared.windows.removeAll { $0 === window }
            if NSApplication.shared.windows.isEmpty {
                PostQuitMessage(0)
            }
            #endif
            return 0

        default:
            return DefWindowProcW(hwnd, uMsg, wParam, lParam)
        }
    }

    private func createNativeWindow() {
        let className = "SAGCustomChromeWindowHostClass"
        let hInstance = GetModuleHandleW(nil)
        NSWindow.registerWindowClassIfNeeded(hInstance: hInstance)
        
        var dwStyle: DWORD = DWORD(WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_THICKFRAME)
        if styleMask.contains(.miniaturizable) {
            dwStyle |= DWORD(WS_MINIMIZEBOX)
        }
        if styleMask.contains(.resizable) {
            dwStyle |= DWORD(WS_MAXIMIZEBOX)
        }

        className.withCString(encodedAs: UTF16.self) { classPtr in
            title.withCString(encodedAs: UTF16.self) { titlePtr in
                let hwnd = CreateWindowExW(
                    DWORD(WS_EX_APPWINDOW),
                    classPtr,
                    titlePtr,
                    dwStyle,
                    Int32(frame.origin.x),
                    Int32(frame.origin.y),
                    Int32(frame.size.width),
                    Int32(frame.size.height),
                    nil,
                    nil,
                    hInstance,
                    nil
                )
                self.hwnd = hwnd

                if let hwnd {
                    let ptr = Int(bitPattern: Unmanaged.passUnretained(self).toOpaque())
                    SetWindowLongPtrW(hwnd, GWLP_USERDATA, LONG_PTR(ptr))
                    // Initialize hardware Direct2D Native Render Target
                    let initialSize = NSSize(width: Double(frame.size.width), height: Double(frame.size.height))
                    self.renderTarget = D2DNativeRenderTarget(hwnd: UnsafeMutableRawPointer(hwnd), size: initialSize)
                }

                if styleMask.contains(.fullSizeContentView) {
                    var margins = MARGINS(cxLeftWidth: 1, cxRightWidth: 1, cyTopHeight: 1, cyBottomHeight: 1)
                    DwmExtendFrameIntoClientArea(hwnd, &margins)
                    SetWindowPos(hwnd, nil, 0, 0, 0, 0, UINT(SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED))
                }
            }
        }
    }
    #endif
}

// MARK: - Application & Win32 Message Loop

/// Application delegate protocol (`AppKit.NSApplicationDelegate`).
public protocol NSApplicationDelegate: AnyObject {
    func applicationDidFinishLaunching(_ notification: Any)
}

/// The singleton application manager, running the Win32 message loop on Windows (`AppKit.NSApplication`).
@MainActor
public final class NSApplication {
    public static let shared = NSApplication()
    public weak var delegate: (any NSApplicationDelegate)?
    public private(set) var isRunning: Bool = false
    public internal(set) var windows: [NSWindow] = []
    public var keyWindow: NSWindow? { windows.first(where: { $0.isVisible }) }

    private init() {}

    public func run() {
        self.isRunning = true
        delegate?.applicationDidFinishLaunching(())

        #if canImport(WinSDK)
        var msg = MSG()
        while isRunning && GetMessageW(&msg, nil, 0, 0) {
            TranslateMessage(&msg)
            DispatchMessageW(&msg)
        }
        #endif
    }

    public func stop(_ sender: Any? = nil) {
        self.isRunning = false
        #if canImport(WinSDK)
        PostQuitMessage(0)
        #endif
    }
}

@MainActor
public let NSApp = NSApplication.shared

// MARK: - Screen

/// An object that describes the attributes of a computer’s monitor (`AppKit.NSScreen`).
public final class NSScreen: Sendable {
    public let frame: NSRect
    public let scaleFactor: Double

    public init(frame: NSRect = NSRect(x: 0, y: 0, width: 1920, height: 1080), scaleFactor: Double = 1.0) {
        self.frame = frame
        self.scaleFactor = scaleFactor
    }

    public static var main: NSScreen? {
        NSScreen()
    }
}

// MARK: - Pasteboard & MIME Types (NSPasteboard)

/// An object that transfers data to and from the pasteboard server (`AppKit.NSPasteboard`).
public final class NSPasteboard: @unchecked Sendable {
    /// Standard pasteboard types and MIME mappings.
    public struct PasteboardType: Equatable, Hashable, RawRepresentable, Sendable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        public static let string = PasteboardType("public.utf8-plain-text")
        public static let html = PasteboardType("public.html")
        public static let png = PasteboardType("public.png")
        public static let tiff = PasteboardType("public.tiff")
        public static let fileURL = PasteboardType("public.file-url")
        public static let pdf = PasteboardType("com.adobe.pdf")
        public static let rtfd = PasteboardType("com.apple.rtfd")
    }

    /// The shared general pasteboard.
    public static let general = NSPasteboard()

    private var inMemoryStorage: [PasteboardType: Data] = [:]
    private let lock = NSLock()

    public init() {}

    /// Clears the contents of the pasteboard.
    @discardableResult
    public func clearContents() -> Int {
        lock.lock()
        defer { lock.unlock() }
        inMemoryStorage.removeAll()

        #if canImport(WinSDK)
        if OpenClipboard(nil) {
            EmptyClipboard()
            CloseClipboard()
        }
        #endif
        return 1
    }

    /// Sets string content onto the pasteboard.
    @discardableResult
    public func setString(_ string: String, forType type: PasteboardType = .string) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if let data = string.data(using: .utf8) {
            inMemoryStorage[type] = data
        }

        #if canImport(WinSDK)
        if type == .string && OpenClipboard(nil) {
            EmptyClipboard()
            let utf16 = Array(string.utf16) + [0]
            let byteCount = utf16.count * MemoryLayout<UInt16>.stride
            if let hGlobal = GlobalAlloc(UINT(GHND), byteCount) {
                if let pGlobal = GlobalLock(hGlobal) {
                    _ = memcpy(pGlobal, utf16, byteCount)
                    GlobalUnlock(hGlobal)
                    SetClipboardData(UINT(CF_UNICODETEXT), hGlobal)
                }
            }
            CloseClipboard()
            return true
        }
        #endif
        return true
    }

    /// Reads string content from the pasteboard.
    public func string(forType type: PasteboardType = .string) -> String? {
        #if canImport(WinSDK)
        if type == .string && OpenClipboard(nil) {
            defer { CloseClipboard() }
            if let hData = GetClipboardData(UINT(CF_UNICODETEXT)) {
                if let pData = GlobalLock(hData) {
                    let wStr = pData.assumingMemoryBound(to: UInt16.self)
                    let result = String(decodingCString: wStr, as: UTF16.self)
                    GlobalUnlock(hData)
                    return result
                }
            }
        }
        #endif

        lock.lock()
        defer { lock.unlock() }
        guard let data = inMemoryStorage[type] else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Sets raw data for a specific MIME pasteboard type.
    @discardableResult
    public func setData(_ data: Data, forType type: PasteboardType) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        inMemoryStorage[type] = data
        return true
    }

    /// Reads raw data for a specific MIME pasteboard type.
    public func data(forType type: PasteboardType) -> Data? {
        lock.lock()
        defer { lock.unlock() }
        return inMemoryStorage[type]
    }
}

// MARK: - Menus & Context Menu (NSMenu & NSMenuItem)

/// An item in a menu (`AppKit.NSMenuItem`).
public final class NSMenuItem: @unchecked Sendable {
    public var title: String
    public var action: (() -> Void)?
    public var keyEquivalent: String
    public var isEnabled: Bool
    public var tag: Int
    public var submenu: NSMenu?

    public init(
        title: String,
        action: (() -> Void)? = nil,
        keyEquivalent: String = ""
    ) {
        self.title = title
        self.action = action
        self.keyEquivalent = keyEquivalent
        self.isEnabled = true
        self.tag = 0
        self.submenu = nil
    }
}

/// An application or context menu (`AppKit.NSMenu`).
public final class NSMenu: @unchecked Sendable {
    public var title: String
    public private(set) var items: [NSMenuItem] = []

    public init(title: String = "") {
        self.title = title
    }

    public func addItem(_ item: NSMenuItem) {
        items.append(item)
    }

    public func addItem(withTitle title: String, action: (() -> Void)? = nil, keyEquivalent: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: keyEquivalent)
        addItem(item)
        return item
    }

    /// Pops up the context menu at the specified location in a window view.
    @MainActor
    public func popUp(positioning item: NSMenuItem? = nil, at location: NSPoint, in view: NSView) {
        #if canImport(WinSDK)
        guard let window = view.window, let hwnd = window.hwnd else { return }
        guard let hMenu = CreatePopupMenu() else { return }
        defer { DestroyMenu(hMenu) }

        var itemActions: [UINT: () -> Void] = [:]

        for (index, menuItem) in items.enumerated() {
            let cmdId = UINT(1000 + index)
            itemActions[cmdId] = menuItem.action

            let utf16 = Array(menuItem.title.utf16) + [0]
            utf16.withUnsafeBufferPointer { buffer in
                AppendMenuW(hMenu, UINT(MF_STRING), UINT_PTR(cmdId), buffer.baseAddress)
            }
        }

        var pt = POINT(x: LONG(location.x), y: LONG(location.y))
        ClientToScreen(hwnd, &pt)

        let selected = TrackPopupMenu(
            hMenu,
            UINT(TPM_RIGHTBUTTON | TPM_RETURNCMD | TPM_NONOTIFY),
            pt.x,
            pt.y,
            0,
            hwnd,
            nil
        )

        if selected > 0, let action = itemActions[UINT(selected)] {
            action()
        }
        #endif
    }
}

// MARK: - Accessibility Engine (NSAccessibility & UIA Mapping)

/// Standard accessibility roles (`AppKit.NSAccessibility.Role`).
public struct NSAccessibilityRole: Equatable, Hashable, RawRepresentable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public static let button = NSAccessibilityRole("AXButton")
    public static let staticText = NSAccessibilityRole("AXStaticText")
    public static let textField = NSAccessibilityRole("AXTextField")
    public static let checkBox = NSAccessibilityRole("AXCheckBox")
    public static let slider = NSAccessibilityRole("AXSlider")
    public static let group = NSAccessibilityRole("AXGroup")
    public static let window = NSAccessibilityRole("AXWindow")
    public static let splitView = NSAccessibilityRole("AXSplitView")
}

/// Standard protocol for accessible UI elements (`AppKit.NSAccessibilityElementProtocol`).
public protocol NSAccessibilityElementProtocol: AnyObject {
    var accessibilityRole: NSAccessibilityRole? { get }
    var accessibilityLabel: String? { get }
    var accessibilityValue: Any? { get }
    var accessibilityFrame: NSRect { get }
    var accessibilityChildren: [any NSAccessibilityElementProtocol]? { get }
    func accessibilityPerformAction(_ action: String) -> Bool
}

/// A concrete accessible node exposing the view hierarchy to screen readers.
open class NSAccessibilityElement: NSAccessibilityElementProtocol, @unchecked Sendable {
    public var accessibilityRole: NSAccessibilityRole?
    public var accessibilityLabel: String?
    public var accessibilityValue: Any?
    public var accessibilityFrame: NSRect
    public var accessibilityChildren: [any NSAccessibilityElementProtocol]?

    public init(
        role: NSAccessibilityRole? = nil,
        label: String? = nil,
        value: Any? = nil,
        frame: NSRect = .zero
    ) {
        self.accessibilityRole = role
        self.accessibilityLabel = label
        self.accessibilityValue = value
        self.accessibilityFrame = frame
        self.accessibilityChildren = nil
    }

    open func accessibilityPerformAction(_ action: String) -> Bool {
        true
    }
}
#endif
