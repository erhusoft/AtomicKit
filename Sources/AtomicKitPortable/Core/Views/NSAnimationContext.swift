#if !canImport(AppKit)
import Foundation

/// Settings shared by a group of animation changes (`AppKit.NSAnimationContext`).
open class NSAnimationContext: NSObject {
    private final class GroupStack: NSObject {
        var contexts: [NSAnimationContext] = [NSAnimationContext()]
    }

    private static var groupStack: GroupStack {
        let dictionary = Thread.current.threadDictionary
        let key = "AtomicKit.NSAnimationContext.groups"
        if let stack = dictionary[key] as? GroupStack {
            return stack
        }
        let stack = GroupStack()
        dictionary[key] = stack
        return stack
    }

    /// The duration requested for changes in this group.
    open var duration: TimeInterval = 0

    /// The closure called when the group finishes.
    open var completionHandler: (() -> Void)?

    /// Tracks in-flight timed animations scheduled within this group so `completionHandler` fires after they end.
    var activeAnimations: Int = 0
    private var groupEnded: Bool = false

    func beginTimedAnimation() {
        activeAnimations += 1
    }

    func finishTimedAnimation() {
        activeAnimations = max(0, activeAnimations - 1)
        if groupEnded, activeAnimations == 0 {
            let handler = completionHandler
            completionHandler = nil
            handler?()
        }
    }

    /// Whether property changes may animate implicitly.
    open var allowsImplicitAnimation: Bool = false

    /// The animation settings for the active group.
    open class var current: NSAnimationContext {
        groupStack.contexts[groupStack.contexts.count - 1]
    }

    /// Begins a nested animation group.
    open class func beginGrouping() {
        let group = NSAnimationContext()
        let parent = current
        group.duration = parent.duration
        group.allowsImplicitAnimation = parent.allowsImplicitAnimation
        groupStack.contexts.append(group)
    }

    /// Closes the active animation group and invokes its completion handler once any timed animations complete.
    open class func endGrouping() {
        let stack = groupStack
        guard stack.contexts.count > 1 else { return }
        let context = stack.contexts.removeLast()
        context.groupEnded = true
        if context.activeAnimations == 0 {
            let handler = context.completionHandler
            context.completionHandler = nil
            handler?()
        }
    }

    /// Applies changes inside a temporary animation group.
    open class func runAnimationGroup(_ changes: (NSAnimationContext) -> Void) {
        beginGrouping()
        changes(current)
        endGrouping()
    }

    /// Applies changes inside a temporary animation group and runs `completionHandler` when it completes.
    open class func runAnimationGroup(_ changes: (NSAnimationContext) -> Void, completionHandler: (() -> Void)?) {
        beginGrouping()
        let context = current
        if let completionHandler {
            context.completionHandler = completionHandler
        }
        changes(context)
        endGrouping()
    }
}
#endif
