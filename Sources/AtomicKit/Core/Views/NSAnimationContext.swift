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

    /// Closes the active animation group and invokes its completion handler.
    open class func endGrouping() {
        let stack = groupStack
        guard stack.contexts.count > 1 else { return }
        let context = stack.contexts.removeLast()
        context.completionHandler?()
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
