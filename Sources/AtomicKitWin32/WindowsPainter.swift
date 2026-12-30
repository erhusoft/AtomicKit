#if os(Windows)
import AtomicKitPortable
import AtomicGraphics
import AtomicText
import Foundation

/// Draws what AtomicKit has of its own, the title bars and the menus, with Direct2D.
@MainActor final class WindowsPainter {
    private let canvas = D2DCanvasCreate()!
    private var cachedTitleLine: (title: String, width: Double, line: DWTextLayout)?

    isolated deinit { D2DCanvasDestroy(canvas) }

    func titleLine(_ text: String, width: Double) -> DWTextLayout? {
        if let cached = cachedTitleLine, cached.title == text, cached.width == width {
            return cached.line
        }
        guard let line = Self.line(text, size: 13, weight: 600, width: width) else { return nil }
        cachedTitleLine = (text, width, line)
        return line
    }

    struct Color {
        var red, green, blue, alpha: Double
        init(_ red: Double, _ green: Double, _ blue: Double, _ alpha: Double = 1) { (self.red, self.green, self.blue, self.alpha) = (red, green, blue, alpha) }
        init(gray: Double, _ alpha: Double = 1) { self.init(gray, gray, gray, alpha) }
    }

    /// Draws again an area of a target, from its corner.
    func paint(_ target: any D2DRenderTargetBackend, size: NSSize, _ draw: () -> Void) {
        var keeps = false
        guard let native = (target as? D2DNativeRenderTarget)?.native, size.width >= 1, size.height >= 1,
              D2DCanvasBegin(canvas, native, UInt32(size.width), UInt32(size.height), 1, &keeps) else { return }
        D2DCanvasBeginArea(canvas, 0, 0, size.width, size.height)
        draw()
        D2DCanvasEndArea(canvas)
        _ = D2DCanvasEnd(canvas, 0, 0)
    }

    private func with(_ color: Color, _ body: (inout D2DCanvasPaint) -> Void) {
        var paint = D2DCanvasPaint()
        paint.color = (color.red, color.green, color.blue, color.alpha)
        body(&paint)
    }

    func fill(x: Double, y: Double, width: Double, height: Double, radius: Double = 0, _ color: Color) {
        with(color) {
            if radius > 0 { D2DCanvasFillRounded(canvas, x, y, width, height, radius, &$0) } else { D2DCanvasFillRect(canvas, x, y, width, height, &$0) }
        }
    }

    /// Lines from point to point, or what they enclose.
    func lines(_ points: [(Double, Double)], width: Double?, _ color: Color) {
        let verbs = [UInt8(0)] + Array(repeating: UInt8(1), count: points.count - 1) + (width == nil ? [4] : []), numbers = points.flatMap { [$0.0, $0.1] }
        verbs.withUnsafeBufferPointer { verbs in
            numbers.withUnsafeBufferPointer { numbers in
                var path = D2DCanvasPath(verbs: verbs.baseAddress, count: verbs.count, points: numbers.baseAddress, isEvenOdd: false)
                with(color) { paint in
                    guard let width else { return D2DCanvasFill(canvas, &path, &paint) }
                    var stroke = D2DCanvasStroke()
                    (stroke.width, stroke.cap, stroke.join, stroke.miterLimit) = (width, 1, 1, 10)
                    D2DCanvasStrokePath(canvas, &path, &paint, &stroke)
                }
            }
        }
    }

    static func font(size: Double, weight: Double = 400) -> DWTextFont {
        let family = DWTextFont.isInstalled("Segoe UI Variable Text") ? "Segoe UI Variable Text" : "Segoe UI"
        return DWTextFont(family: family, size: size, weight: weight)
    }

    /// A line of text, ready to be measured and drawn. It ends in an ellipsis when it is longer than `width`.
    static func line(_ text: String, size: Double, weight: Double = 400, width: Double? = nil) -> DWTextLayout? {
        let layout = DWTextLayout(text, font: font(size: size, weight: weight))
        if let layout, let width, layout.size.width > width { layout.truncate(width: max(1, width), height: size * 1.6) }
        return layout
    }

    func draw(_ line: DWTextLayout, x: Double, y: Double, _ color: Color) {
        with(color) { D2DCanvasDrawText(canvas, line.native, x, y, &$0, nil, 0) }
    }
}

extension NSWindow {
    static let titlebarHeight = 38.0

    /// What is behind the views, as in the windows of the Mac.
    var windowsBackground: CGColor {
        isDark ? CGColor(red: 40 / 255, green: 40 / 255, blue: 40 / 255, alpha: 1) : CGColor(red: 246 / 255, green: 246 / 255, blue: 246 / 255, alpha: 1)
    }

    /// Background and separator of a non-over-content titlebar, plus centered title when no toolbar is shown.
    func paintTitlebarBackground(in target: any D2DRenderTargetBackend) {
        guard !isTitlebarOverContent else { return }
        let width = frame.size.width.rounded(.down), height = effectiveToolbarHeight, isDark = isDark
        let bgShade = isActive ? (isDark ? 0.215 : 0.965) : (isDark ? 0.165 : 0.945)
        painter.paint(target, size: NSSize(width: width, height: height)) {
            painter.fill(x: 0, y: 0, width: width, height: height, .init(gray: bgShade))
            painter.fill(x: 0, y: height - 1, width: width, height: 1, .init(gray: 0, isDark ? 0.55 : 0.12))
            if !showsToolbar, !title.isEmpty, titleVisibility == .visible, let line = painter.titleLine(title, width: max(0, width - 160)) {
                let size = line.size
                painter.draw(line, x: ((width - size.width) / 2).rounded(), y: ((height - size.height) / 2 - 0.5).rounded(),
                             .init(gray: isDark ? 1 : 0, isActive ? 0.85 : 0.4))
            }
        }
    }

    /// The three macOS-style traffic light buttons on the leading edge of the title bar.
    func paintTrafficLights(in target: any D2DRenderTargetBackend) {
        let isDark = isDark
        let x0 = trafficLightX
        let y = trafficLightY
        let stripH = trafficLightStripHeight
        painter.paint(target, size: NSSize(width: x0 + 64, height: stripH)) {
            let isLit = isActive || isTrafficLightHovered, off = WindowsPainter.Color(gray: isDark ? 0.33 : 0.82)
            let closeHidden = isStandardButtonHidden(.closeButton)
            let miniHidden = isStandardButtonHidden(.miniaturizeButton)
            let zoomHidden = isStandardButtonHidden(.zoomButton)
            let buttons: [(x: Double, color: WindowsPainter.Color, isShown: Bool, hidden: Bool)] = [
                (x0, .init(1, 0.373, 0.341), styleMask.contains(.closable), closeHidden),
                (x0 + 20, .init(0.996, 0.737, 0.18), styleMask.contains(.miniaturizable), miniHidden),
                (x0 + 40, .init(0.157, 0.788, 0.251), styleMask.contains(.resizable), zoomHidden),
            ]
            for button in buttons where !button.hidden {
                painter.fill(x: button.x + 0.5, y: y, width: 13, height: 13, radius: 6.5, isLit && button.isShown ? button.color : off)
            }
            if isTrafficLightHovered {
                let ink = WindowsPainter.Color(gray: 0, 0.55)
                let dx = x0 - 12.0
                let dy = y - 12.5
                if !closeHidden {
                    painter.lines([(16.6 + dx, 16.6 + dy), (21.4 + dx, 21.4 + dy)], width: 1.3, ink)
                    painter.lines([(21.4 + dx, 16.6 + dy), (16.6 + dx, 21.4 + dy)], width: 1.3, ink)
                }
                if !miniHidden {
                    painter.lines([(35.8 + dx, 19 + dy), (42.2 + dx, 19 + dy)], width: 1.4, ink)
                }
                if !zoomHidden {
                    painter.lines([(56.2 + dx, 16.2 + dy), (60.4 + dx, 16.2 + dy), (56.2 + dx, 20.4 + dy)], width: nil, ink)
                    painter.lines([(61.8 + dx, 21.8 + dy), (57.6 + dx, 21.8 + dy), (61.8 + dx, 17.6 + dy)], width: nil, ink)
                }
            }
        }
    }
}
#endif
