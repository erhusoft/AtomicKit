#if os(Windows)
import AtomicKitPortable
/// Paces the frames an animation asks for when they change nothing on screen, such as an animation scrolled out of
/// sight: the clock still ticks 60 times a second, but after half a second of frames that show nothing new only one tick
/// in six makes a frame. The animations go by time, so they are where they should be when they come back into sight.
/// Anything that draws the window again brings back the full rate at once.
@MainActor public final class WindowsFramePacer {
    /// Frames in a row that changed nothing before it slows down: half a second at 60 frames a second.
    public static let idleFrameLimit = 30
    /// While slowed down, one tick in this many makes a frame: 10 frames a second.
    public static let slowTickInterval = 6

    private var idleFrames = 0
    private var skippedTicks = 0

    public init() {}

    /// Whether it is slowed down now.
    public var isSlowedDown: Bool { idleFrames >= Self.idleFrameLimit }

    /// Whether this tick of the clock should make a frame.
    public func shouldMakeFrame() -> Bool {
        guard isSlowedDown else { return true }
        skippedTicks += 1
        guard skippedTicks >= Self.slowTickInterval else { return false }
        skippedTicks = 0
        return true
    }

    /// Tells it whether the frame it let through changed what is on screen.
    public func frameMade(changedScreen: Bool) {
        if changedScreen { reset() } else { idleFrames = min(idleFrames + 1, Self.idleFrameLimit) }
    }

    /// The window was drawn again, for whatever reason: frames go at the full rate again.
    public func reset() {
        idleFrames = 0
        skippedTicks = 0
    }
}
#endif
