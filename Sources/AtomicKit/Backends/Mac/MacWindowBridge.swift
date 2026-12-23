import Foundation
import AtomicGraphics

#if canImport(Darwin)
import ObjectiveC
import CoreFoundation
import class AppKit.NSColor

// MARK: - Global Dynamic Class Registrations

@MainActor private var _registeredViewClass: AnyClass?
@MainActor private var _registeredDelegateClass: AnyClass?

@MainActor
private func getOrCreateNativeHostingViewClass() -> AnyClass? {
    if let cls = _registeredViewClass { return cls }
    guard let superCls = objc_getClass("NSView") as? AnyClass else { return nil }

    let className = "SAGMacNativeHostingView"
    if let existing = objc_getClass(className) as? AnyClass {
        _registeredViewClass = existing
        return existing
    }

    guard let newCls = objc_allocateClassPair(superCls, className, 0) else { return nil }

    // Habilitar acceptsFirstResponder para recibir eventos de teclado
    let selAcceptsFirst = sel_registerName("acceptsFirstResponder")
    let impAcceptsFirst: @convention(c) (AnyObject, Selector) -> Bool = { _, _ in true }
    class_addMethod(newCls, selAcceptsFirst, unsafeBitCast(impAcceptsFirst, to: IMP.self), "B@:")

    // Enrutar mouseDown:
    let selMouseDown = sel_registerName("mouseDown:")
    let impMouseDown: @convention(c) (AnyObject, Selector, AnyObject) -> Void = { selfObj, _cmd, event in
        MacWindowBridge.handleNativeMouseEvent(view: selfObj, event: event, type: .leftMouseDown)
    }
    class_addMethod(newCls, selMouseDown, unsafeBitCast(impMouseDown, to: IMP.self), "v@:@")

    // Enrutar mouseUp:
    let selMouseUp = sel_registerName("mouseUp:")
    let impMouseUp: @convention(c) (AnyObject, Selector, AnyObject) -> Void = { selfObj, _cmd, event in
        MacWindowBridge.handleNativeMouseEvent(view: selfObj, event: event, type: .leftMouseUp)
    }
    class_addMethod(newCls, selMouseUp, unsafeBitCast(impMouseUp, to: IMP.self), "v@:@")

    // Enrutar mouseMoved:
    let selMouseMoved = sel_registerName("mouseMoved:")
    let impMouseMoved: @convention(c) (AnyObject, Selector, AnyObject) -> Void = { selfObj, _cmd, event in
        MacWindowBridge.handleNativeMouseEvent(view: selfObj, event: event, type: .mouseMoved)
    }
    class_addMethod(newCls, selMouseMoved, unsafeBitCast(impMouseMoved, to: IMP.self), "v@:@")

    // Enrutar mouseDragged:
    let selMouseDragged = sel_registerName("mouseDragged:")
    let impMouseDragged: @convention(c) (AnyObject, Selector, AnyObject) -> Void = { selfObj, _cmd, event in
        MacWindowBridge.handleNativeMouseEvent(view: selfObj, event: event, type: .leftMouseDragged)
    }
    class_addMethod(newCls, selMouseDragged, unsafeBitCast(impMouseDragged, to: IMP.self), "v@:@")

    // Enrutar keyDown:
    let selKeyDown = sel_registerName("keyDown:")
    let impKeyDown: @convention(c) (AnyObject, Selector, AnyObject) -> Void = { selfObj, _cmd, event in
        MacWindowBridge.handleNativeKeyEvent(view: selfObj, event: event, type: .keyDown)
    }
    class_addMethod(newCls, selKeyDown, unsafeBitCast(impKeyDown, to: IMP.self), "v@:@")

    // Enrutar keyUp:
    let selKeyUp = sel_registerName("keyUp:")
    let impKeyUp: @convention(c) (AnyObject, Selector, AnyObject) -> Void = { selfObj, _cmd, event in
        MacWindowBridge.handleNativeKeyEvent(view: selfObj, event: event, type: .keyUp)
    }
    class_addMethod(newCls, selKeyUp, unsafeBitCast(impKeyUp, to: IMP.self), "v@:@")

    objc_registerClassPair(newCls)
    _registeredViewClass = newCls
    return newCls
}

@MainActor
private func getOrCreateNativeDelegateClass() -> AnyClass? {
    if let cls = _registeredDelegateClass { return cls }
    guard let superCls = objc_getClass("NSObject") as? AnyClass else { return nil }

    let className = "SAGMacNativeWindowDelegate"
    if let existing = objc_getClass(className) as? AnyClass {
        _registeredDelegateClass = existing
        return existing
    }

    guard let newCls = objc_allocateClassPair(superCls, className, 0) else { return nil }

    // Interceptar cierre de ventana
    let selWillClose = sel_registerName("windowWillClose:")
    let impWillClose: @convention(c) (AnyObject, Selector, AnyObject) -> Void = { selfObj, _cmd, notif in
        MacWindowBridge.handleNativeWindowClose(delegate: selfObj)
    }
    class_addMethod(newCls, selWillClose, unsafeBitCast(impWillClose, to: IMP.self), "v@:@")

    // Interceptar redimensionado de ventana (windowDidResize:)
    let selDidResize = sel_registerName("windowDidResize:")
    let impDidResize: @convention(c) (AnyObject, Selector, AnyObject) -> Void = { selfObj, _cmd, notif in
        MacWindowBridge.handleNativeWindowResize(delegate: selfObj)
    }
    class_addMethod(newCls, selDidResize, unsafeBitCast(impDidResize, to: IMP.self), "v@:@")

    objc_registerClassPair(newCls)
    _registeredDelegateClass = newCls
    return newCls
}

// MARK: - MacWindowBridge

/// A lightweight native window bridge on macOS that hosts the view hierarchy and dispatches events.
@MainActor @preconcurrency
public final class MacWindowBridge {
    public weak var window: NSWindow?
    private var nativeWindow: AnyObject?
    private var nativeHostingView: AnyObject?
    private var nativeDelegate: AnyObject?

    // Render Target reutilizable para evitar asignaciones continuas en resize
    private var reusableSoftwareTarget: SoftwarePixelBufferRenderTarget?

    // Debouncing / Coalescing para resize suave a 60-120 fps
    private var resizeWorkItem: DispatchWorkItem?
    private var renderScheduled = false
    private var layerConfigured = false
    private var lastRenderDuration: Double = 0

    // CoreGraphics dynamic symbols
    private let cgHandle: UnsafeMutableRawPointer?

    private static var activeViewBridges: [ObjectIdentifier: MacWindowBridge] = [:]
    private static var activeDelegateBridges: [ObjectIdentifier: MacWindowBridge] = [:]

    public init(window: NSWindow) {
        self.window = window
        _ = dlopen("/System/Library/Frameworks/AppKit.framework/AppKit", RTLD_NOW)
        self.cgHandle = dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_NOW)
    }

    public func present() {
        guard let window = self.window else { return }
        
        guard let nsWindowClass = objc_getClass("NSWindow") as? AnyClass else { return }
        let selAlloc = sel_registerName("alloc")
        let selInit = sel_registerName("initWithContentRect:styleMask:backing:defer:")
        let selMakeKey = sel_registerName("makeKeyAndOrderFront:")
        let selSetTitle = sel_registerName("setTitle:")
        let selCenter = sel_registerName("center")
        let selSetContentView = sel_registerName("setContentView:")
        let selSetDelegate = sel_registerName("setDelegate:")
        let selSetAcceptsMouseMoved = sel_registerName("setAcceptsMouseMovedEvents:")

        // StyleMask: Titled(1) | Closable(2) | Miniaturizable(4) | Resizable(8)
        var styleMaskVal: UInt = 0
        if window.styleMask.contains(.titled) { styleMaskVal |= 1 }
        if window.styleMask.contains(.closable) { styleMaskVal |= 2 }
        if window.styleMask.contains(.miniaturizable) { styleMaskVal |= 4 }
        if window.styleMask.contains(.resizable) { styleMaskVal |= 8 }
        if styleMaskVal == 0 { styleMaskVal = 1 | 2 | 4 | 8 }
        let backingStoreVal: UInt = 2 // Buffered

        let rawAlloc = (nsWindowClass as AnyObject).perform(selAlloc).takeUnretainedValue()
        
        var nativeRect = CoreFoundation.CGRect()
        nativeRect.origin.x = window.frame.origin.x
        nativeRect.origin.y = window.frame.origin.y
        nativeRect.size.width = window.frame.size.width
        nativeRect.size.height = window.frame.size.height
        
        typealias InitWithRectFn = @convention(c) (AnyObject, Selector, CoreFoundation.CGRect, UInt, UInt, Bool) -> AnyObject
        let initImp = class_getMethodImplementation(nsWindowClass, selInit)!
        let initFn = unsafeBitCast(initImp, to: InitWithRectFn.self)
        let rawWindow = initFn(rawAlloc, selInit, nativeRect, styleMaskVal, backingStoreVal, false)
        self.nativeWindow = rawWindow

        let selSetBackgroundColor = sel_registerName("setBackgroundColor:")
        typealias SetBackgroundColorFn = @convention(c) (AnyObject, Selector, AnyObject) -> Void
        if let backgroundColorImp = class_getMethodImplementation(object_getClass(rawWindow), selSetBackgroundColor) {
            let setBackgroundColorFn = unsafeBitCast(backgroundColorImp, to: SetBackgroundColorFn.self)
            setBackgroundColorFn(rawWindow, selSetBackgroundColor, AppKit.NSColor.windowBackgroundColor)
        }

        _ = (rawWindow as AnyObject).perform(selCenter)
        _ = (rawWindow as AnyObject).perform(selSetTitle, with: (window.title as NSString))

        // Configurar tamaño mínimo nativo para evitar colapso de bordes
        let selSetMinSize = sel_registerName("setContentMinSize:")
        typealias SetSizeFn = @convention(c) (AnyObject, Selector, CoreFoundation.CGSize) -> Void
        if let minImp = class_getMethodImplementation(nsWindowClass, selSetMinSize) {
            let minSize = CoreFoundation.CGSize(width: window.minSize.width, height: window.minSize.height)
            unsafeBitCast(minImp, to: SetSizeFn.self)(rawWindow, selSetMinSize, minSize)
        }

        typealias SetBoolFn = @convention(c) (AnyObject, Selector, Bool) -> Void
        if let movedImp = class_getMethodImplementation(nsWindowClass, selSetAcceptsMouseMoved) {
            let setMovedFn = unsafeBitCast(movedImp, to: SetBoolFn.self)
            setMovedFn(rawWindow, selSetAcceptsMouseMoved, true)
        }

        if let delClass = getOrCreateNativeDelegateClass() {
            let delAlloc = (delClass as AnyObject).perform(selAlloc).takeUnretainedValue()
            let rawDel = (delAlloc as AnyObject).perform(sel_registerName("init")).takeUnretainedValue()
            typealias SetDelegateFn = @convention(c) (AnyObject, Selector, AnyObject) -> Void
            let setDelImp = class_getMethodImplementation(nsWindowClass, selSetDelegate)!
            let setDelFn = unsafeBitCast(setDelImp, to: SetDelegateFn.self)
            setDelFn(rawWindow, selSetDelegate, rawDel)
            self.nativeDelegate = rawDel
            MacWindowBridge.activeDelegateBridges[ObjectIdentifier(rawDel)] = self
        }

        if let contentView = window.contentView, let hostClass = getOrCreateNativeHostingViewClass() {
            let viewAlloc = (hostClass as AnyObject).perform(selAlloc).takeUnretainedValue()
            let selInitFrame = sel_registerName("initWithFrame:")
            typealias InitFrameFn = @convention(c) (AnyObject, Selector, CoreFoundation.CGRect) -> AnyObject
            let initFrameImp = class_getMethodImplementation(hostClass, selInitFrame)!
            let initFrameFn = unsafeBitCast(initFrameImp, to: InitFrameFn.self)
            
            var contentRect = CoreFoundation.CGRect()
            contentRect.size.width = contentView.frame.size.width
            contentRect.size.height = contentView.frame.size.height
            let rawView = initFrameFn(viewAlloc, selInitFrame, contentRect)
            
            let selSetWantsLayer = sel_registerName("setWantsLayer:")
            if let wantsLayerImp = class_getMethodImplementation(hostClass, selSetWantsLayer) {
                let setWantsLayerFn = unsafeBitCast(wantsLayerImp, to: SetBoolFn.self)
                setWantsLayerFn(rawView, selSetWantsLayer, true)
            }
            
            typealias SetContentViewFn = @convention(c) (AnyObject, Selector, AnyObject) -> Void
            let setContentImp = class_getMethodImplementation(nsWindowClass, selSetContentView)!
            let setContentFn = unsafeBitCast(setContentImp, to: SetContentViewFn.self)
            setContentFn(rawWindow, selSetContentView, rawView)
            
            self.nativeHostingView = rawView
            MacWindowBridge.activeViewBridges[ObjectIdentifier(rawView)] = self

            renderToNativeLayer()
        }

        _ = (rawWindow as AnyObject).perform(selMakeKey, with: nil)

        self.nativeWindow = rawWindow

        if let nsAppClass = objc_getClass("NSApplication") as? AnyClass {
            let selShared = sel_registerName("sharedApplication")
            let selActivate = sel_registerName("activateIgnoringOtherApps:")
            let selSetPolicy = sel_registerName("setActivationPolicy:")
            typealias SharedFn = @convention(c) (AnyClass, Selector) -> AnyObject
            typealias ActivateFn = @convention(c) (AnyObject, Selector, Bool) -> Void
            typealias SetPolicyFn = @convention(c) (AnyObject, Selector, Int) -> Bool

            let sharedImpl = unsafeBitCast(class_getMethodImplementation(object_getClass(nsAppClass), selShared), to: SharedFn.self)
            let sharedApp = sharedImpl(nsAppClass, selShared)

            if let policyImp = class_getMethodImplementation(nsAppClass, selSetPolicy) {
                let policyFn = unsafeBitCast(policyImp, to: SetPolicyFn.self)
                _ = policyFn(sharedApp, selSetPolicy, 0)
            }

            let actImpl = unsafeBitCast(class_getMethodImplementation(nsAppClass, selActivate), to: ActivateFn.self)
            actImpl(sharedApp, selActivate, true)
        }
    }

    /// Renders the current content view directly to a native CGImage and updates the layer contents.
    public func renderToNativeLayer() {
        guard let window = self.window,
              let contentView = window.contentView,
              let rawView = self.nativeHostingView else { return }

        let renderStart = CFAbsoluteTimeGetCurrent()
        defer { lastRenderDuration = CFAbsoluteTimeGetCurrent() - renderStart }

        let scale = currentBackingScale()
        let width = max(1, Int((contentView.frame.size.width * scale).rounded()))
        let height = max(1, Int((contentView.frame.size.height * scale).rounded()))

        let softwareTarget: SoftwarePixelBufferRenderTarget
        if let existing = reusableSoftwareTarget, existing.width == width && existing.height == height {
            softwareTarget = existing
        } else {
            softwareTarget = SoftwarePixelBufferRenderTarget(width: width, height: height)
            self.reusableSoftwareTarget = softwareTarget
        }
        softwareTarget.scale = scale

        let previousTarget = window.renderTarget
        window.renderTarget = softwareTarget

        softwareTarget.beginDraw()
        softwareTarget.clear(color: CGColor(red: 0, green: 0, blue: 0, alpha: 0))
        contentView.draw(contentView.bounds)
        _ = softwareTarget.endDraw()
        window.renderTarget = previousTarget

        guard let cgImageObj = createCGImageDirect(from: softwareTarget.pixels, width: width, height: height) else { return }

        let selLayer = sel_registerName("layer")
        let selSetContents = sel_registerName("setContents:")
        typealias GetLayerFn = @convention(c) (AnyObject, Selector) -> AnyObject?
        typealias SetContentsFn = @convention(c) (AnyObject, Selector, AnyObject) -> Void

        let getLayerImp = class_getMethodImplementation(object_getClass(rawView), selLayer)!
        let getLayerFn = unsafeBitCast(getLayerImp, to: GetLayerFn.self)
        if let layer = getLayerFn(rawView, selLayer) {
            if !layerConfigured {
                layerConfigured = true
                // Anchor the bitmap top-left and clip: while the window is being dragged, the last
                // frame stays undistorted instead of being stretched to the new bounds.
                typealias SetObjFn = @convention(c) (AnyObject, Selector, AnyObject) -> Void
                typealias SetBoolFn = @convention(c) (AnyObject, Selector, Bool) -> Void
                let selOpaque = sel_registerName("setOpaque:")
                if let imp = class_getMethodImplementation(object_getClass(layer), selOpaque) {
                    unsafeBitCast(imp, to: SetBoolFn.self)(layer, selOpaque, false)
                }
                let selGravity = sel_registerName("setContentsGravity:")
                if let imp = class_getMethodImplementation(object_getClass(layer), selGravity) {
                    unsafeBitCast(imp, to: SetObjFn.self)(layer, selGravity, "topLeft" as NSString)
                }
                let selClip = sel_registerName("setMasksToBounds:")
                if let imp = class_getMethodImplementation(object_getClass(layer), selClip) {
                    unsafeBitCast(imp, to: SetBoolFn.self)(layer, selClip, true)
                }
            }
            // Tell Core Animation the image is in device pixels so it is shown 1:1 (crisp on Retina).
            let selSetScale = sel_registerName("setContentsScale:")
            typealias SetScaleFn = @convention(c) (AnyObject, Selector, Double) -> Void
            if let scaleImp = class_getMethodImplementation(object_getClass(layer), selSetScale) {
                unsafeBitCast(scaleImp, to: SetScaleFn.self)(layer, selSetScale, scale)
            }
            let setContentsImp = class_getMethodImplementation(object_getClass(layer), selSetContents)!
            let setContentsFn = unsafeBitCast(setContentsImp, to: SetContentsFn.self)
            setContentsFn(layer, selSetContents, cgImageObj)
        }
    }

    /// Device pixels per point of the screen hosting the native window (1.0 if unavailable).
    private func currentBackingScale() -> Double {
        guard let nativeWindow else { return 1.0 }
        let sel = sel_registerName("backingScaleFactor")
        typealias ScaleFn = @convention(c) (AnyObject, Selector) -> Double
        guard let imp = class_getMethodImplementation(object_getClass(nativeWindow), sel) else { return 1.0 }
        let value = unsafeBitCast(imp, to: ScaleFn.self)(nativeWindow, sel)
        return value >= 1.0 ? value : 1.0
    }

    /// Creates a native CGImage directly from pixel memory without disk, BMP encoding or intermediate representations.
    private func createCGImageDirect(from pixels: [UInt32], width: Int, height: Int) -> AnyObject? {
        guard let handle = self.cgHandle else { return nil }

        guard let symColorSpace = dlsym(handle, "CGColorSpaceCreateDeviceRGB"),
              let symProvider = dlsym(handle, "CGDataProviderCreateWithData"),
              let symCGImage = dlsym(handle, "CGImageCreate"),
              let symCSRelease = dlsym(handle, "CGColorSpaceRelease"),
              let symProvRelease = dlsym(handle, "CGDataProviderRelease") else {
            return nil
        }

        typealias CSCreateFn = @convention(c) () -> UnsafeMutableRawPointer?
        typealias ProvCreateFn = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer?, Int, (@convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer?, Int) -> Void)?) -> UnsafeMutableRawPointer?
        typealias CGImageCreateFn = @convention(c) (Int, Int, Int, Int, Int, UnsafeMutableRawPointer?, UInt32, UnsafeMutableRawPointer?, UnsafePointer<Double>?, Bool, Int32) -> AnyObject?
        typealias ReleaseFn = @convention(c) (UnsafeMutableRawPointer?) -> Void

        let csFn = unsafeBitCast(symColorSpace, to: CSCreateFn.self)
        let provFn = unsafeBitCast(symProvider, to: ProvCreateFn.self)
        let imgFn = unsafeBitCast(symCGImage, to: CGImageCreateFn.self)
        let csRelFn = unsafeBitCast(symCSRelease, to: ReleaseFn.self)
        let provRelFn = unsafeBitCast(symProvRelease, to: ReleaseFn.self)

        guard let cs = csFn() else { return nil }
        defer { csRelFn(cs) }

        var pixelsCopy = pixels
        guard let prov = provFn(nil, &pixelsCopy, pixelsCopy.count * 4, nil) else { return nil }
        defer { provRelFn(prov) }

        // kCGBitmapByteOrder32Little (4 << 12) | kCGImageAlphaPremultipliedFirst (2)
        let bitmapInfo: UInt32 = (4 << 12) | 2
        return imgFn(width, height, 8, 32, width * 4, cs, bitmapInfo, prov, nil, false, 0)
    }

    // MARK: - Native Resize Handling (Coalesced / Debounced)

    public static func handleNativeWindowResize(delegate: AnyObject) {
        guard let bridge = activeDelegateBridges[ObjectIdentifier(delegate)],
              let window = bridge.window,
              let rawView = bridge.nativeHostingView else { return }

        let selFrame = sel_registerName("frame")
        typealias GetRectFn = @convention(c) (AnyObject, Selector) -> CoreFoundation.CGRect

        let getFrameImp = class_getMethodImplementation(object_getClass(rawView), selFrame)!
        let getFrameFn = unsafeBitCast(getFrameImp, to: GetRectFn.self)
        let newRect = getFrameFn(rawView, selFrame)

        let newWidth = max(window.minSize.width, Double(newRect.size.width))
        let newHeight = max(window.minSize.height, Double(newRect.size.height))

        var newOrigin = window.frame.origin
        if let rawWin = bridge.nativeWindow {
            let winFrame = unsafeBitCast(class_getMethodImplementation(object_getClass(rawWin), selFrame)!, to: GetRectFn.self)(rawWin, selFrame)
            newOrigin = NSPoint(x: Double(winFrame.origin.x), y: Double(winFrame.origin.y))
        }

        window.frame = NSRect(x: newOrigin.x, y: newOrigin.y, width: newWidth, height: newHeight)
        if let contentView = window.contentView {
            contentView.frame = NSRect(x: 0, y: 0, width: newWidth, height: newHeight)
        }

        guard !bridge.renderScheduled else { return }
        bridge.renderScheduled = true
        let delay = max(0.016, bridge.lastRenderDuration * 1.5)
        let workItem = DispatchWorkItem { [weak bridge] in
            guard let bridge else { return }
            bridge.renderScheduled = false
            bridge.renderToNativeLayer()
        }
        bridge.resizeWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }

    // MARK: - Native Event Handling

    public static func handleNativeMouseEvent(view: AnyObject, event: AnyObject, type: NSEventType) {
        guard let bridge = activeViewBridges[ObjectIdentifier(view)],
              let window = bridge.window,
              let contentView = window.contentView else { return }

        let selLoc = sel_registerName("locationInWindow")
        typealias LocFn = @convention(c) (AnyObject, Selector) -> CoreFoundation.CGPoint
        let locImp = class_getMethodImplementation(object_getClass(event), selLoc)!
        let locFn = unsafeBitCast(locImp, to: LocFn.self)
        let pt = locFn(event, selLoc)

        let selClickCount = sel_registerName("clickCount")
        typealias ClickCountFn = @convention(c) (AnyObject, Selector) -> Int
        let clickCount: Int
        if let ccImp = class_getMethodImplementation(object_getClass(event), selClickCount) {
            clickCount = max(1, unsafeBitCast(ccImp, to: ClickCountFn.self)(event, selClickCount))
        } else {
            clickCount = 1
        }

        let flippedY = max(0.0, contentView.frame.size.height - pt.y)
        let location = NSPoint(x: pt.x, y: flippedY)

        guard let syntheticEvent = NSEvent.mouseEvent(
            with: type,
            location: location,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: 0,
            context: nil,
            eventNumber: 0,
            clickCount: clickCount,
            pressure: 1.0
        ) else { return }

        switch type {
        case .leftMouseDown:
            contentView.mouseDown(with: syntheticEvent)
            if window.consumeNativeWindowDragRequest() {
                bridge.performNativeWindowDrag(with: event)
            }
            bridge.renderToNativeLayer()
        case .leftMouseUp:
            contentView.mouseUp(with: syntheticEvent)
            bridge.renderToNativeLayer()
        case .mouseMoved:
            contentView.mouseMoved(with: syntheticEvent)
            updateCursorForLocation(location, in: contentView)
        case .leftMouseDragged:
            contentView.mouseDragged(with: syntheticEvent)
        default:
            break
        }
    }

    public static func handleNativeKeyEvent(view: AnyObject, event: AnyObject, type: NSEventType) {
        guard let bridge = activeViewBridges[ObjectIdentifier(view)],
              let window = bridge.window,
              let contentView = window.contentView else { return }

        let selChars = sel_registerName("characters")
        let selKeyCode = sel_registerName("keyCode")
        typealias CharsFn = @convention(c) (AnyObject, Selector) -> NSString?
        typealias KeyCodeFn = @convention(c) (AnyObject, Selector) -> UInt16

        let charsImp = class_getMethodImplementation(object_getClass(event), selChars)!
        let charsFn = unsafeBitCast(charsImp, to: CharsFn.self)
        let str = charsFn(event, selChars) as String? ?? ""

        let codeImp = class_getMethodImplementation(object_getClass(event), selKeyCode)!
        let codeFn = unsafeBitCast(codeImp, to: KeyCodeFn.self)
        let code = codeFn(event, selKeyCode)

        let syntheticEvent = NSEvent(
            type: type,
            location: .zero,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: 0,
            characters: str,
            keyCode: code,
            deltaX: 0,
            deltaY: 0
        )

        switch type {
        case .keyDown:
            contentView.keyDown(with: syntheticEvent)
        case .keyUp:
            contentView.keyUp(with: syntheticEvent)
        default:
            break
        }

        bridge.renderToNativeLayer()
    }

    private static var lastCursorStyle: NSCursorStyle?

    private static func updateCursorForLocation(_ point: NSPoint, in contentView: NSView) {
        let style = contentView.cursorStyle(at: point)
        guard style != lastCursorStyle else { return }
        guard let cursorCls = objc_getClass("NSCursor") as? AnyClass else { return }
        lastCursorStyle = style

        let selName: String
        switch style {
        case .arrow: selName = "arrowCursor"
        case .pointingHand: selName = "pointingHandCursor"
        case .iBeam: selName = "IBeamCursor"
        case .resizeLeftRight: selName = "resizeLeftRightCursor"
        case .resizeUpDown: selName = "resizeUpDownCursor"
        case .openHand: selName = "openHandCursor"
        case .closedHand: selName = "closedHandCursor"
        }
        let selGetter = sel_registerName(selName)
        let selSet = sel_registerName("set")
        typealias CursorGetterFn = @convention(c) (AnyClass, Selector) -> AnyObject
        typealias SetFn = @convention(c) (AnyObject, Selector) -> Void

        let getterImpl = unsafeBitCast(class_getMethodImplementation(object_getClass(cursorCls), selGetter), to: CursorGetterFn.self)
        let cursor = getterImpl(cursorCls, selGetter)
        let setImpl = unsafeBitCast(class_getMethodImplementation(object_getClass(cursor), selSet), to: SetFn.self)
        setImpl(cursor, selSet)
    }

    public static func handleNativeWindowClose(delegate: AnyObject) {
        if let bridge = activeDelegateBridges[ObjectIdentifier(delegate)] {
            let logicalWindow = bridge.window
            bridge.cleanupNativeReferences()
            logicalWindow?.orderOut(nil)
            if let logicalWindow {
                NSApplication.shared.windows.removeAll { $0 === logicalWindow }
            }
        }
        if NSApplication.shared.windows.allSatisfy({ !$0.isVisible }) {
            NSApplication.shared.stop(nil)
        }
    }

    private func cleanupNativeReferences() {
        resizeWorkItem?.cancel()
        resizeWorkItem = nil
        renderScheduled = false
        reusableSoftwareTarget = nil
        if let rawView = self.nativeHostingView {
            MacWindowBridge.activeViewBridges.removeValue(forKey: ObjectIdentifier(rawView))
        }
        if let rawDel = self.nativeDelegate {
            MacWindowBridge.activeDelegateBridges.removeValue(forKey: ObjectIdentifier(rawDel))
        }
        if let nativeWindow = self.nativeWindow {
            let selSetDelegate = sel_registerName("setDelegate:")
            typealias SetDelegateNilFn = @convention(c) (AnyObject, Selector, AnyObject?) -> Void
            if let imp = class_getMethodImplementation(object_getClass(nativeWindow), selSetDelegate) {
                unsafeBitCast(imp, to: SetDelegateNilFn.self)(nativeWindow, selSetDelegate, nil)
            }
        }
        self.nativeWindow = nil
        self.nativeHostingView = nil
        self.nativeDelegate = nil
    }

    public func close() {
        let rawWindow = self.nativeWindow
        cleanupNativeReferences()
        guard let rawWindow else { return }
        let selClose = sel_registerName("close")
        typealias CloseFn = @convention(c) (AnyObject, Selector) -> Void
        let closeImpl = unsafeBitCast(class_getMethodImplementation(object_getClass(rawWindow), selClose), to: CloseFn.self)
        closeImpl(rawWindow, selClose)
    }

    /// Mueve la ventana nativa de macOS (`AppKit.NSWindow`) al origen indicado.
    /// Se usa para el arrastre manual de la ventana desde el chrome custom de SwiftUI.
    public func moveNativeWindow(to point: NSPoint) {
        guard let nativeWindow = self.nativeWindow else { return }
        let selSetFrameOrigin = sel_registerName("setFrameOrigin:")
        typealias SetFrameOriginFn = @convention(c) (AnyObject, Selector, CoreFoundation.CGPoint) -> Void
        if let imp = class_getMethodImplementation(object_getClass(nativeWindow), selSetFrameOrigin) {
            let fn = unsafeBitCast(imp, to: SetFrameOriginFn.self)
            let cgPoint = CoreFoundation.CGPoint(x: Double(point.x), y: Double(point.y))
            fn(nativeWindow, selSetFrameOrigin, cgPoint)
        }
    }

    private func performNativeWindowDrag(with event: AnyObject) {
        guard let nativeWindow = self.nativeWindow else { return }
        let selector = sel_registerName("performWindowDragWithEvent:")
        guard let implementation = class_getMethodImplementation(object_getClass(nativeWindow), selector) else {
            return
        }

        typealias PerformDragFn = @convention(c) (AnyObject, Selector, AnyObject) -> Void
        unsafeBitCast(implementation, to: PerformDragFn.self)(nativeWindow, selector, event)
    }

    /// Redimensiona el área de contenido de la ventana nativa de macOS.
    public func setNativeContentSize(_ size: NSSize) {
        guard let nativeWindow = self.nativeWindow else { return }
        let selSetContentSize = sel_registerName("setContentSize:")
        typealias SetContentSizeFn = @convention(c) (AnyObject, Selector, CoreFoundation.CGSize) -> Void
        if let imp = class_getMethodImplementation(object_getClass(nativeWindow), selSetContentSize) {
            let cgSize = CoreFoundation.CGSize(width: Double(size.width), height: Double(size.height))
            unsafeBitCast(imp, to: SetContentSizeFn.self)(nativeWindow, selSetContentSize, cgSize)
        }
    }

    /// Alterna el estado maximizado/restaurado (zoom) de la ventana nativa de macOS.
    public func zoomNativeWindow() {
        guard let nativeWindow = self.nativeWindow else { return }
        let selZoom = sel_registerName("zoom:")
        typealias ZoomFn = @convention(c) (AnyObject, Selector, AnyObject?) -> Void
        if let imp = class_getMethodImplementation(object_getClass(nativeWindow), selZoom) {
            unsafeBitCast(imp, to: ZoomFn.self)(nativeWindow, selZoom, nil)
        }
    }

    /// Minimizes the native macOS window.
    public func miniaturizeNativeWindow() {
        guard let nativeWindow = self.nativeWindow else { return }
        let selMiniaturize = sel_registerName("miniaturize:")
        typealias MiniaturizeFn = @convention(c) (AnyObject, Selector, AnyObject?) -> Void
        if let imp = class_getMethodImplementation(object_getClass(nativeWindow), selMiniaturize) {
            unsafeBitCast(imp, to: MiniaturizeFn.self)(nativeWindow, selMiniaturize, nil)
        }
    }
}
#endif
