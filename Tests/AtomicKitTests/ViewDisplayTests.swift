import class Foundation.NSCoder
import Testing
import AtomicGraphics
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

/// A view that fills its bounds with a color through `drawingContext`, as a view that draws by itself does. With
/// `overflow` it fills past them, as a view that draws carelessly does.
@MainActor private final class Fill: NSView {
    let color: CGColor
    var overflow: Double = 0
    /// How many times `layout` ran.
    var layouts = 0
    var movedToSuperview = 0
    var leftSuperview = 0

    init(_ color: CGColor, _ frame: NSRect, overflow: Double = 0) {
        self.color = color
        self.overflow = overflow
        super.init(frame: frame)
    }
    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = drawingContext else { return }
        context.setFillColor(color)
        context.fill(bounds.insetBy(dx: -overflow, dy: -overflow))
    }

    override func layout() { layouts += 1 }
    override func viewDidMoveToSuperview() {
        if superview == nil { leftSuperview += 1 } else { movedToSuperview += 1 }
    }
}

/// What the view hierarchy does when it is drawn, as on the Mac: a view is drawn where its superview holds it, and
/// over it what it holds, back to front; a hidden view is not drawn, nor what it holds; what a view with an opacity
/// draws goes as one group; and a view that clips shows what it holds inside its bounds only.
@MainActor @Suite(.serialized) struct ViewDisplayTests {
    private let background = CGColor(red: 0, green: 0, blue: 1, alpha: 1)
    private let red = CGColor(red: 1, green: 0, blue: 0, alpha: 1)
    private let green = CGColor(red: 0, green: 1, blue: 0, alpha: 1)
    private let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)

    /// Draws `root` over the background, in a 100 by 100 window, and hands the result over.
    private func drawn(_ root: NSView, size: NSSize = NSSize(width: 100, height: 100)) -> SoftwarePixelBufferRenderTarget {
        let target = SoftwarePixelBufferRenderTarget(width: Int(size.width), height: Int(size.height))
        target.beginDraw()
        target.clear(color: background)
        root.display(NSRect(x: 0, y: 0, width: size.width, height: size.height), in: target)
        #expect(target.endDraw())
        return target
    }

    private func pixel(_ target: SoftwarePixelBufferRenderTarget, x: Int, y: Int) -> [Int] {
        let value = target.pixels[y * target.width + x]
        return [Int((value >> 16) & 0xFF), Int((value >> 8) & 0xFF), Int(value & 0xFF), Int((value >> 24) & 0xFF)]
    }

    private func expect(_ target: SoftwarePixelBufferRenderTarget, _ color: CGColor, at x: Int, _ y: Int, sourceLocation: SourceLocation = #_sourceLocation) {
        let red = Int((color.red * 255).rounded()), green = Int((color.green * 255).rounded()), blue = Int((color.blue * 255).rounded())
        let alpha = Int((color.alpha * 255).rounded())
        let value = pixel(target, x: x, y: y)
        // The rasterizer truncates each channel: one unit off is the same color.
        let isColor = zip(value, [red, green, blue, alpha]).allSatisfy { abs($0 - $1) <= 1 }
        #expect(isColor, "at (\(x), \(y)) expected \([red, green, blue, alpha]), got \(value)", sourceLocation: sourceLocation)
    }

    @Test func aViewIsDrawnWhereItsSuperviewHoldsItAndWhatItHoldsOverIt() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        let child = Fill(red, NSRect(x: 10, y: 20, width: 20, height: 10))
        let grandchild = Fill(green, NSRect(x: 5, y: 5, width: 4, height: 4))
        child.addSubview(grandchild)
        root.addSubview(child)

        let target = drawn(root)
        expect(target, red, at: 15, 24)
        expect(target, background, at: 5, 24)
        expect(target, background, at: 35, 24)
        // Over the red, where the child holds it: 5 and 5 into the child.
        expect(target, green, at: 16, 26)
        expect(target, red, at: 12, 22)
    }

    @Test func aHiddenViewIsNotDrawnNorWhatItHolds() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        let child = Fill(red, NSRect(x: 10, y: 10, width: 20, height: 20))
        let grandchild = Fill(green, NSRect(x: 2, y: 2, width: 4, height: 4))
        child.addSubview(grandchild)
        root.addSubview(child)

        expect(drawn(root), red, at: 18, 18)
        expect(drawn(root), green, at: 13, 13)
        child.isHidden = true
        let hidden = drawn(root)
        expect(hidden, background, at: 18, 18)
        expect(hidden, background, at: 13, 13)
        child.isHidden = false
        grandchild.isHidden = true
        let hiddenGrandchild = drawn(root)
        expect(hiddenGrandchild, red, at: 13, 13)
    }

    @Test func whatAViewWithAnOpacityDrawsGoesAsOneGroup() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        let child = Fill(white, NSRect(x: 10, y: 10, width: 20, height: 20))
        child.alphaValue = 0.5
        // Opaque, over the white of the view it is in: inside the group it wins, and the group is half see-through.
        let grandchild = Fill(red, NSRect(x: 2, y: 2, width: 4, height: 4))
        child.addSubview(grandchild)
        root.addSubview(child)

        let target = drawn(root)
        expect(target, CGColor(red: 0.5, green: 0.5, blue: 1, alpha: 1), at: 18, 18)
        expect(target, CGColor(red: 0.5, green: 0, blue: 0.5, alpha: 1), at: 13, 13)
    }

    @Test func aViewThatClipsShowsWhatItHoldsInsideItsBoundsOnly() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        let child = Fill(background, NSRect(x: 10, y: 10, width: 20, height: 20))
        // Past the bounds of the child, which end at 30.
        let grandchild = Fill(red, NSRect(x: 10, y: 10, width: 20, height: 20))
        child.addSubview(grandchild)
        root.addSubview(child)

        // By default a view does not clip.
        expect(drawn(root), red, at: 35, 35)
        child.clipsToBounds = true
        let clipped = drawn(root)
        expect(clipped, red, at: 25, 25)
        expect(clipped, background, at: 30, 30)
        expect(clipped, background, at: 35, 35)
    }

    /// As the system does (probe `views` of Probes), a view that clips clips its own drawing as well: what it draws
    /// past its bounds does not show.
    @Test func aViewThatClipsClipsItsOwnDrawingToo() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        let child = Fill(red, NSRect(x: 10, y: 10, width: 20, height: 20), overflow: 10)
        child.clipsToBounds = true
        root.addSubview(child)

        let target = drawn(root)
        expect(target, red, at: 25, 25)
        expect(target, background, at: 6, 25)
        expect(target, background, at: 34, 25)
        expect(target, background, at: 25, 6)
        expect(target, background, at: 25, 34)
    }

    /// As the system does (probe `views` of Probes), the opacity of the content view of a window shows: what it draws
    /// goes as one group at its opacity.
    @Test func theOpacityOfTheRootShows() {
        let root = Fill(white, NSRect(x: 0, y: 0, width: 100, height: 100))
        root.alphaValue = 0.5
        let target = drawn(root)
        expect(target, CGColor(red: 0.5, green: 0.5, blue: 1, alpha: 1), at: 50, 50)
    }

    /// Assigning the subviews keeps the hierarchy: the ones that came out are untied, the ones that came in are tied
    /// to the view, its window and its responder chain.
    @Test func assigningTheSubviewsKeepsTheHierarchy() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        let first = Fill(red, NSRect(x: 0, y: 0, width: 10, height: 10))
        let second = Fill(green, NSRect(x: 0, y: 0, width: 10, height: 10))
        root.addSubview(first)
        root.subviews = [second]

        #expect(first.superview == nil, "what came out is not held anymore")
        #expect(first.nextResponder == nil)
        #expect(second.superview === root, "what came in is held by the view")
        #expect(second.nextResponder === root)
        #expect(root.subviews.count == 1 && root.subviews[0] === second)
    }

    @Test func aViewWithoutASuperviewIsDrawnWhereItsFrameIs() {
        // The content view of a window, or an item of its toolbar: its frame is in the coordinates of the window.
        let item = Fill(red, NSRect(x: 30, y: 40, width: 10, height: 10))
        let target = drawn(item)
        expect(target, red, at: 35, 45)
        expect(target, background, at: 25, 45)
        expect(target, background, at: 42, 45)

        let held = Fill(green, NSRect(x: 2, y: 2, width: 4, height: 4))
        item.addSubview(held)
        let withHeld = drawn(item)
        expect(withHeld, green, at: 34, 44)
    }

    @Test func theHierarchyKnowsWhoHoldsWhom() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        let first = Fill(red, NSRect(x: 0, y: 0, width: 10, height: 10))
        let second = Fill(green, NSRect(x: 0, y: 0, width: 10, height: 10))
        root.addSubview(first)
        root.addSubview(second)
        #expect(first.superview === root)
        #expect(second.superview === root)
        #expect(first.nextResponder === root)
        #expect(first.movedToSuperview == 1)
        #expect(root.subviews.count == 2 && root.subviews[0] === first && root.subviews[1] === second)

        // Putting a view in a view again puts it over the others, and out of the one that held it.
        let other = NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
        other.addSubview(second)
        #expect(root.subviews.count == 1 && root.subviews[0] === first)
        #expect(second.superview === other)
        #expect(second.leftSuperview == 1)
        #expect(second.movedToSuperview == 2)

        second.removeFromSuperview()
        #expect(second.superview == nil)
        #expect(second.nextResponder == nil)
        #expect(other.subviews.isEmpty)
        #expect(second.leftSuperview == 2)

        #expect(first.isDescendant(of: first))
        #expect(first.isDescendant(of: root))
        #expect(!root.isDescendant(of: first))
    }

    @Test func pointsAndVisiblePartsFollowTheHierarchy() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        let child = Fill(red, NSRect(x: 10, y: 10, width: 40, height: 40))
        child.clipsToBounds = true
        // From 30 to 50 inside the child, whose bounds end at 40.
        let grandchild = Fill(green, NSRect(x: 30, y: 30, width: 20, height: 20))
        child.addSubview(grandchild)
        root.addSubview(child)

        #expect(root.frameInWindow == NSRect(x: 0, y: 0, width: 100, height: 100))
        #expect(grandchild.frameInWindow == NSRect(x: 40, y: 40, width: 20, height: 20))
        #expect(grandchild.visibleRect == NSRect(x: 0, y: 0, width: 10, height: 10))
        #expect(child.visibleRect == child.bounds)

        // (5, 5) of the grandchild is at (45, 45) in the window.
        #expect(grandchild.convert(NSPoint(x: 5, y: 5), to: nil) == NSPoint(x: 45, y: 45))
        #expect(grandchild.convert(NSPoint(x: 5, y: 5), to: child) == NSPoint(x: 35, y: 35))
        #expect(root.convert(NSPoint(x: 45, y: 45), from: nil) == NSPoint(x: 45, y: 45))
        #expect(child.convert(NSPoint(x: 45, y: 45), from: nil) == NSPoint(x: 35, y: 35))

        // The view under a point, given where its superview holds it.
        #expect(root.hitTest(NSPoint(x: 45, y: 45)) === grandchild)
        #expect(root.hitTest(NSPoint(x: 15, y: 15)) === child)
        #expect(root.hitTest(NSPoint(x: 55, y: 55)) === root)
        #expect(root.hitTest(NSPoint(x: 120, y: 5)) == nil)
        grandchild.isHidden = true
        #expect(root.hitTest(NSPoint(x: 45, y: 45)) === child)
        #expect(grandchild.hitTest(NSPoint(x: 1, y: 1)) == nil)

        // A view that has no superview is asked in the coordinates of the window.
        let item = Fill(red, NSRect(x: 30, y: 40, width: 10, height: 10))
        #expect(item.hitTest(NSPoint(x: 35, y: 45)) === item)
        #expect(item.hitTest(NSPoint(x: 25, y: 45)) == nil)
    }

    @Test func theTreeIsLaidOutWhenAskedAndOnlyWhatHasToBe() {
        let root = Fill(red, NSRect(x: 0, y: 0, width: 100, height: 100))
        let child = Fill(red, NSRect(x: 0, y: 0, width: 50, height: 50))
        let grandchild = Fill(green, NSRect(x: 0, y: 0, width: 10, height: 10))
        child.addSubview(grandchild)
        root.addSubview(child)
        #expect(!root.needsLayout)

        grandchild.needsLayout = true
        #expect(grandchild.needsLayout)
        #expect(child.needsLayout, "a view has to be laid out when what it holds has to")
        #expect(root.needsLayout)
        root.layoutSubtreeIfNeeded()
        #expect(grandchild.layouts == 1)
        #expect(child.layouts == 0)
        #expect(root.layouts == 0)
        #expect(!root.needsLayout)

        root.layoutSubtreeIfNeeded()
        #expect(grandchild.layouts == 1, "what is laid out is not laid out again")

        // A change of size lays the view out, as before.
        child.frame = NSRect(x: 0, y: 0, width: 60, height: 50)
        #expect(child.layouts == 1)
    }
}
