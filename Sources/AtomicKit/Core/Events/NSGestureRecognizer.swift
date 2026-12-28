#if !canImport(AppKit)
import Dispatch
import Foundation
import AtomicGraphics

/// The current phase of gesture recognition.
public enum NSGestureRecognizerState: Int, Sendable {
    case possible = 0
    case began = 1
    case changed = 2
    case ended = 3
    case cancelled = 4
    case failed = 5

    /// The successful state of a discrete recognizer.
    public static let recognized = Self.ended
}

/// Recognizes an input sequence and sends an action when its state advances.
///
/// Override the event methods to implement a custom gesture. Set ``state``
/// as the gesture progresses. Actions run on the next main-queue turn with
/// the recognizer as their sender.
@MainActor
open class NSGestureRecognizer {
    public typealias State = NSGestureRecognizerState

    /// The receiver of the named action. A nil receiver uses the responder chain.
    open weak var target: AnyObject?

    /// The registered action to send when the gesture is recognized or changes.
    open var action: Selector?

    /// A local gesture action that takes precedence over the named action.
    public var onAction: (@MainActor (NSGestureRecognizer) -> Void)?

    /// The view whose events the recognizer receives.
    public internal(set) weak var view: NSView?

    private var currentState: State = .possible
    private var reportedState: State?
    private var stateRevision = 0
    private var lastLocationInWindow = NSPoint.zero

    /// The phase currently visible to the gesture's action handler.
    open var state: State {
        get { reportedState ?? currentState }
        set {
            currentState = newValue
            stateRevision &+= 1
            guard newValue != .possible else { return }
            let revision = stateRevision
            DispatchQueue.main.async { [weak self] in
                self?.deliver(newValue, revision: revision)
            }
        }
    }

    private func deliver(_ phase: State, revision: Int) {
        reportedState = phase
        defer {
            reportedState = nil
            if stateRevision == revision, phase == .ended || phase == .cancelled || phase == .failed {
                currentState = .possible
            }
        }
        guard phase != .failed else { return }
        if let onAction {
            onAction(self)
        } else if let action {
            NSApp.sendAction(action, to: target, from: self)
        }
    }

    /// Creates a recognizer with a weak target and a registered action name.
    public init(target: Any?, action: Selector?) {
        self.target = target.map { $0 as AnyObject }
        self.action = action
    }

    /// Creates a recognizer with a local Swift closure.
    public convenience init(onAction: @escaping @MainActor (NSGestureRecognizer) -> Void) {
        self.init(target: nil, action: nil)
        self.onAction = onAction
    }

    /// Returns the most recent mouse location in the given view, or in window coordinates.
    open func location(in view: NSView?) -> NSPoint {
        view?.actionLocation(fromWindow: lastLocationInWindow) ?? lastLocationInWindow
    }

    /// Receives a primary button press during recognition.
    open func mouseDown(with event: NSEvent) {}

    /// Receives movement while the primary button is held.
    open func mouseDragged(with event: NSEvent) {}

    /// Receives the end of a primary button press.
    open func mouseUp(with event: NSEvent) {}

    func receive(_ event: NSEvent) {
        lastLocationInWindow = event.locationInWindow
        switch event.type {
        case .leftMouseDown: mouseDown(with: event)
        case .leftMouseDragged: mouseDragged(with: event)
        case .leftMouseUp: mouseUp(with: event)
        default: break
        }
    }
}

/// A continuous gesture that begins after the primary mouse button is held.
open class NSPressGestureRecognizer: NSGestureRecognizer {
    /// The time in seconds required before a press is recognized.
    open var minimumPressDuration: TimeInterval = 0.5

    /// The maximum pointer movement in points before the press starts.
    open var allowableMovement: AtomicGraphics.CGFloat = 10

    private var pendingPress: Task<Void, Never>?
    private var startLocation: NSPoint?
    private var recognizedPress = false

    open override func mouseDown(with event: NSEvent) {
        pendingPress?.cancel()
        startLocation = event.locationInWindow
        recognizedPress = false
        state = .possible
        let delay = minimumPressDuration
        guard delay.isFinite else { return }
        pendingPress = Task { @MainActor [weak self] in
            do { try await Task.sleep(for: .seconds(max(0, delay))) } catch { return }
            guard let self, !Task.isCancelled, self.startLocation != nil else { return }
            self.recognizedPress = true
            self.state = .began
        }
    }

    open override func mouseDragged(with event: NSEvent) {
        guard let startLocation else { return }
        if recognizedPress {
            state = .changed
        } else if hypot(event.locationInWindow.x - startLocation.x, event.locationInWindow.y - startLocation.y) > allowableMovement {
            endPress(.failed)
        }
    }

    open override func mouseUp(with event: NSEvent) {
        guard startLocation != nil else { return }
        endPress(recognizedPress ? .ended : .failed)
    }

    private func endPress(_ phase: State) {
        pendingPress?.cancel()
        pendingPress = nil
        startLocation = nil
        recognizedPress = false
        state = phase
    }
}
#endif
