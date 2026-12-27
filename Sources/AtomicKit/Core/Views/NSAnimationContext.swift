#if !canImport(AppKit)
import Foundation

/// Settings shared by a group of animation changes.
///
/// - Note: Pending in AtomicKit: Applies changes immediately and stores group settings. Timed animations are pending.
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

    private var pendingDuration: TimeInterval = 0

    /// The duration requested for changes in this group.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var duration: TimeInterval {
        get {
            AtomicKitPending.note("NSAnimationContext.duration")
            return pendingDuration
        }
        set {
            AtomicKitPending.note("NSAnimationContext.duration")
            pendingDuration = newValue
        }
    }

    private var pendingCompletionHandler: (() -> Void)?

    /// The closure called when the group finishes.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var completionHandler: (() -> Void)? {
        get {
            AtomicKitPending.note("NSAnimationContext.completionHandler")
            return pendingCompletionHandler
        }
        set {
            AtomicKitPending.note("NSAnimationContext.completionHandler")
            pendingCompletionHandler = newValue
        }
    }

    private var pendingAllowsImplicitAnimation: Bool = false

    /// Whether property changes may animate implicitly.
    ///
    /// - Note: Pending in AtomicKit: Stores the assigned value for later reads.
    open var allowsImplicitAnimation: Bool {
        get {
            AtomicKitPending.note("NSAnimationContext.allowsImplicitAnimation")
            return pendingAllowsImplicitAnimation
        }
        set {
            AtomicKitPending.note("NSAnimationContext.allowsImplicitAnimation")
            pendingAllowsImplicitAnimation = newValue
        }
    }

    /// The animation settings for the active group.
    ///
    /// - Note: Pending in AtomicKit: Returns the current thread-local context.
    open class var current: NSAnimationContext {
        AtomicKitPending.note("NSAnimationContext.current")
        return groupStack.contexts[groupStack.contexts.count - 1]
    }

    /// Begins a nested animation group.
    ///
    /// - Note: Pending in AtomicKit: Creates an independent context for the group.
    open class func beginGrouping() {
        AtomicKitPending.note("NSAnimationContext.beginGrouping()")
        let group = NSAnimationContext()
        let parent = current
        group.pendingDuration = parent.pendingDuration
        group.pendingAllowsImplicitAnimation = parent.pendingAllowsImplicitAnimation
        groupStack.contexts.append(group)
    }

    /// Closes the active animation group.
    ///
    /// - Note: Pending in AtomicKit: Invokes its completion immediately, without a timed animation.
    open class func endGrouping() {
        AtomicKitPending.note("NSAnimationContext.endGrouping()")
        let stack = groupStack
        guard stack.contexts.count > 1 else { return }
        let context = stack.contexts.removeLast()
        context.pendingCompletionHandler?()
    }

    /// Applies changes inside a temporary animation group.
    ///
    /// - Note: Pending in AtomicKit: Runs the changes synchronously.
    open class func runAnimationGroup(_ changes: (NSAnimationContext) -> Void) {
        AtomicKitPending.note("NSAnimationContext.runAnimationGroup(_:)")
        beginGrouping()
        changes(current)
        endGrouping()
    }
}
#endif
