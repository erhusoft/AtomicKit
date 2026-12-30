#if os(Windows)
import AtomicGraphics
import AtomicText
import Foundation

/// Windows system glyphs corresponding to the names accepted by system images.
enum WindowsSystemSymbols {
    static let family = DWTextFont.isInstalled("Segoe Fluent Icons") ? "Segoe Fluent Icons" : "Segoe MDL2 Assets"

    static let icons: [String: UInt16] = [
        "info": 0xE946, "info.circle": 0xE946, "questionmark.circle": 0xE9CE, "exclamationmark.circle": 0xE783,
        "exclamationmark.triangle": 0xE7BA, "exclamationmark.triangle.fill": 0xE814, "checkmark.circle": 0xE930, "checkmark.circle.fill": 0xEC61,
        "xmark.circle": 0xEA39, "xmark.circle.fill": 0xEB90, "square.grid.2x2": 0xECA5, "list.bullet": 0xE8FD, "list.number": 0xE9D5,
        "doc.text": 0xE8A5, "doc.richtext": 0xE8A5, "doc": 0xE7C3, "doc.on.doc": 0xE8C8, "doc.on.clipboard": 0xE77F, "clipboard": 0xE77F,
        "mappin": 0xE707, "mappin.and.ellipse": 0xE707, "map": 0xE707, "location": 0xE81D, "arrow.up.arrow.down": 0xE8CB,
        "square.and.arrow.up": 0xE72D, "square.and.arrow.down": 0xE896, "square.and.pencil": 0xE70F, "pencil": 0xE70F,
        "speaker": 0xE992, "speaker.fill": 0xE992, "speaker.wave.1": 0xE993, "speaker.wave.2": 0xE994, "speaker.wave.3": 0xE995,
        "speaker.wave.3.fill": 0xE995, "speaker.wave.2.fill": 0xE994, "speaker.slash": 0xE74F, "speaker.slash.fill": 0xE74F,
        "person": 0xE77B, "person.fill": 0xEA8C, "person.2": 0xE716, "person.2.fill": 0xE716, "person.3": 0xE902, "person.3.fill": 0xE902,
        "person.badge.plus": 0xE8FA, "slider.horizontal.3": 0xE9E9, "hand.tap": 0xE7C9, "hand.raised": 0xE7C9, "hand.point.up.left": 0xE7C9,
        "hand.thumbsup": 0xE8E1, "hand.thumbsup.fill": 0xE8E1, "hand.thumbsdown": 0xE8E0, "hand.thumbsdown.fill": 0xE8E0,
        "arrow.clockwise": 0xE72C, "arrow.counterclockwise": 0xE7A7, "arrow.uturn.left": 0xE7A7, "arrow.uturn.backward": 0xE7A7,
        "arrow.uturn.right": 0xE7A6, "arrow.uturn.forward": 0xE7A6, "arrow.triangle.2.circlepath": 0xE895,
        "arrow.up": 0xE74A, "arrow.down": 0xE74B, "arrow.left": 0xE72B, "arrow.right": 0xE72A,
        "arrow.up.left.and.arrow.down.right": 0xE740, "arrow.down.right.and.arrow.up.left": 0xE73F, "arrow.left.arrow.right": 0xE8AB,
        "wrench": 0xE90F, "wrench.and.screwdriver": 0xE90F, "hammer": 0xE90F, "wand.and.stars": 0xE771, "sparkles": 0xE771, "paintbrush": 0xE771,
        "tray.full": 0xE7B8, "tray": 0xE7B8, "shippingbox": 0xE7B8, "archivebox": 0xE7B8, "thermometer": 0xE9CA, "thermometer.medium": 0xE9CA,
        "sun.max": 0xE706, "sun.max.fill": 0xE706, "sun.min": 0xE706, "moon": 0xE708, "moon.fill": 0xE708, "cloud": 0xE753, "cloud.fill": 0xE753,
        "cloud.rain": 0xE9C4, "music.note": 0xEC4F, "lock": 0xE72E, "lock.fill": 0xE72E, "lock.open": 0xE785, "eye": 0xE7B3, "eye.slash": 0xED1A,
        "envelope": 0xE715, "envelope.fill": 0xE715, "envelope.open": 0xE8C3, "tray.and.arrow.down": 0xE896, "chart.pie": 0xEB05,
        "chart.line.uptrend.xyaxis": 0xEAFC, "chart.xyaxis.line": 0xE9D2, "building.2": 0xEC07, "building": 0xE731, "books.vertical": 0xE8F1,
        "book": 0xE82D, "book.closed": 0xE82D, "antenna.radiowaves.left.and.right": 0xEC05, "clock": 0xE823, "clock.fill": 0xE823,
        "timer": 0xE916, "stopwatch": 0xE916, "alarm": 0xE919, "hourglass": 0xE916, "eyedropper": 0xEF3C, "folder": 0xE8B7, "folder.fill": 0xE8D5,
        "folder.badge.plus": 0xE8F4, "gear": 0xE713, "gearshape": 0xE713, "gearshape.fill": 0xE713, "gearshape.2": 0xE713, "globe": 0xE774,
        "heart": 0xEB51, "heart.fill": 0xEB52, "house": 0xE80F, "house.fill": 0xEA8A, "magnifyingglass": 0xE721, "paintpalette": 0xE790,
        "paintpalette.fill": 0xE790, "star": 0xE734, "star.fill": 0xE735, "star.leadinghalf.filled": 0xE7C6, "trash": 0xE74D, "trash.fill": 0xE74D,
        "bell": 0xEA8F, "bell.fill": 0xEA8F, "calendar": 0xE787, "camera": 0xE722, "camera.fill": 0xE722, "photo": 0xE91B, "photo.fill": 0xE91B,
        "photo.on.rectangle": 0xE8B9, "photo.on.rectangle.angled": 0xE8B9, "play": 0xE768, "play.fill": 0xF5B0, "pause": 0xE769, "pause.fill": 0xF8AE, "stop": 0xE71A, "stop.fill": 0xE71A,
        "backward.fill": 0xEB9E, "forward.fill": 0xEB9D, "backward.end.fill": 0xF8AC, "forward.end.fill": 0xF8AD, "shuffle": 0xE8B1, "repeat": 0xE8EE,
        "link": 0xE71B, "paperclip": 0xE723, "printer": 0xE749, "bookmark": 0xE8A4, "bookmark.fill": 0xE8A4, "tag": 0xE8EC, "tag.fill": 0xE8EC,
        "flag": 0xE7C1, "flag.fill": 0xEB4B, "pin": 0xE718, "pin.fill": 0xE841, "wifi": 0xE701, "bolt": 0xE945, "bolt.fill": 0xE945,
        "battery.100": 0xE83F, "battery.50": 0xE855, "phone": 0xE717, "phone.fill": 0xE717, "video": 0xE714, "video.fill": 0xE714, "mic": 0xE720,
        "mic.fill": 0xE720, "cart": 0xE7BF, "cart.fill": 0xE7BF, "creditcard": 0xE8C7, "keyboard": 0xE765, "desktopcomputer": 0xE7F4,
        "display": 0xE7F4, "laptopcomputer": 0xE7F8, "iphone": 0xE8EA, "ipad": 0xE70A, "gamecontroller": 0xE7FC, "headphones": 0xE7F6,
        "airplane": 0xE709, "car": 0xE804, "car.fill": 0xE804, "bus": 0xE806, "tram": 0xE7C0, "figure.walk": 0xE805, "leaf": 0xEC0A, "leaf.fill": 0xEC0A,
        "text.alignleft": 0xE8E4, "text.aligncenter": 0xE8E3, "text.alignright": 0xE8E2, "bold": 0xE8DD, "italic": 0xE8DB, "underline": 0xE8DC,
        "textformat": 0xE8D2, "textformat.size": 0xE8E9, "terminal": 0xE756, "scissors": 0xE8C6, "message": 0xE8BD, "message.fill": 0xE8BD,
        "bubble.left": 0xE8BD, "power": 0xE7E8, "shield": 0xEA18, "key": 0xE8D7, "key.fill": 0xE8D7, "ladybug": 0xEBE8, "crop": 0xE7A8,
        "chart.bar.doc.horizontal": 0xE9F9, "externaldrive": 0xEDA2, "server.rack": 0xE968, "network": 0xE968, "qrcode": 0xED14,
        "newspaper": 0xE900, "graduationcap": 0xE7BE, "briefcase": 0xE821, "flame": 0xECAD, "drop": 0xEB42, "drop.fill": 0xEB42,
        "face.smiling": 0xE76E, "gift": 0xE8F1, "wand.and.rays": 0xE771, "cube": 0xF158, "cube.transparent": 0xF158,
        "square.stack.3d.up": 0xE81E, "square.3.layers.3d": 0xE81E,
        "circle.hexagongrid": 0xEC26, "scope": 0xF272, "rectangle.3.group": 0xF246, "clock.arrow.circlepath": 0xE81C,
        "memorychip": 0xE950, "memorychip.fill": 0xE950, "cpu": 0xE950, "cpu.fill": 0xE950,
        "list.bullet.indent": 0xF168, "point.topleft.down.to.point.bottomright.curvepath": 0xEC26,
        "plus.square.on.square": 0xF407, "play.rectangle": 0xEF3B, "rectangle.portrait": 0xEE64,
        "list.bullet.rectangle.portrait": 0xF0E3, "rectangle.and.pencil.and.ellipsis": 0xE8A1,
        "rectangle.bottomhalf.inset.filled": 0xED1E, "plus.rectangle.portrait": 0xF407,
        "plus.square.dashed": 0xEF20, "plus.viewfinder": 0xF19D, "square.and.arrow.down.on.square": 0xE896,
        "person.crop.circle": 0xE77B, "person.badge.key": 0xE748, "hand.wave": 0xE7C9, "hand.point.up.braille": 0xE7C9,
        "arrow.up.to.line": 0xF71C, "arrow.triangle.branch": 0xEC26, "arrow.triangle.swap": 0xF1CB,
        "arrow.triangle.turn.up.right.diamond.fill": 0xE8AB, "chevron.left.forwardslash.chevron.right": 0xE943,
        "curlybraces": 0xE943, "cylinder": 0xEE94, "cylinder.fill": 0xEE94, "cylinder.split.1x2.fill": 0xEE94,
        "doc.text.magnifyingglass": 0xF8A5, "exclamationmark.bubble": 0xE8BD, "text.bubble": 0xE8BD,
        "bubble.middle.top": 0xE90A, "forward.frame": 0xF8AD, "lock.shield": 0xEA18, "shield.lefthalf.filled": 0xEA18,
        "puzzlepiece": 0xEA86, "puzzlepiece.extension": 0xEA86, "puzzlepiece.fill": 0xEA86,
        "waveform.path.ecg": 0xE9D9, "fx": 0xE8EF, "variable": 0xE943, "x.squareroot": 0xE8EF,
        "return": 0xE751, "scroll": 0xE8CB,
    ]

    static func rasterize(_ name: String, size: Double, weight: Double, color: NSColor?) -> [UInt8]? {
        guard let glyph = icons[name], size.isFinite, size > 0, size <= 1024,
              DWTextFont.isInstalled(family), let scalar = Unicode.Scalar(glyph) else { return nil }
        let side = max(1, Int(size.rounded(.up)))
        let font = DWTextFont(family: family, size: size * 0.94, weight: weight)
        guard let layout = DWTextLayout(String(Character(scalar)), font: font),
              let canvas = D2DCanvasCreate() else { return nil }
        defer { D2DCanvasDestroy(canvas) }
        guard D2DCanvasBeginBitmap(canvas, UInt32(side), UInt32(side), 1) else { return nil }
        var paint = D2DCanvasPaint()
        paint.color =
            (color?.redComponent ?? 0, color?.greenComponent ?? 0, color?.blueComponent ?? 0, color?.alphaComponent ?? 1)
        let metrics = font.metrics
        let top = (Double(side) - metrics.ascent - metrics.descent) / 2
        D2DCanvasDrawText(canvas, layout.native, 0, top, &paint, nil, 0)
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard D2DCanvasEndBitmap(canvas, &pixels) else { return nil }
        for index in stride(from: 0, to: pixels.count, by: 4) {
            pixels.swapAt(index, index + 2)
            let alpha = Int(pixels[index + 3])
            if alpha > 0 {
                for channel in index..<(index + 3) {
                    pixels[channel] = UInt8(min(255, Int(pixels[channel]) * 255 / alpha))
                }
            }
        }
        return pixels
    }
}
#endif
