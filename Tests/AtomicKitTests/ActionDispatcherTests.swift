import Testing
@testable import AtomicKitPortable
#if !canImport(AppKit)
import AtomicKit
#endif

@MainActor
struct ActionDispatcherTests {
    private final class Responder {
        let name: String
        weak var next: Responder?
        var arguments: [Int] = []
        init(_ name: String) { self.name = name }
    }

    @Test func explicitTargetReceivesSenderWithoutFallingBack() {
        let dispatcher = ActionDispatcher()
        let explicit = Responder("explicit")
        let fallback = Responder("fallback")
        dispatcher.register("save:", on: explicit) { receiver, sender in
            if let sender = sender as? Int { receiver.arguments.append(sender) }
        }
        dispatcher.register("save:", on: fallback) { receiver, _ in receiver.arguments.append(1) }

        #expect(dispatcher.send("save:", to: explicit, from: 42, candidates: [fallback]))
        #expect(explicit.arguments == [42])
        dispatcher.unregister("save:", from: explicit)
        #expect(!dispatcher.send("save:", to: explicit, from: 42, candidates: [fallback]))
        #expect(fallback.arguments.isEmpty)
        #expect(!dispatcher.send("missing:", to: nil, from: nil, candidates: [explicit, fallback]))
    }

    @Test func nilTargetTraversesTheKeyAndMainWindowsThenTheApplication() {
        let dispatcher = ActionDispatcher()
        let first = Responder("first responder")
        let parent = Responder("superview")
        let key = Responder("key window")
        let keyDelegate = Responder("key delegate")
        let mainFirst = Responder("main first responder")
        let main = Responder("main window")
        let mainDelegate = Responder("main delegate")
        let app = Responder("application")
        let appDelegate = Responder("application delegate")
        first.next = parent
        parent.next = key
        key.next = app
        mainFirst.next = main
        let candidates = ActionDispatcher.candidates(
            key: .init(window: key, firstResponder: first, delegate: keyDelegate),
            main: .init(window: main, firstResponder: mainFirst, delegate: mainDelegate),
            application: app, delegate: appDelegate, next: { ($0 as? Responder)?.next }
        )

        let expected = [first, parent, key, keyDelegate, mainFirst, main, mainDelegate, app, appDelegate]
        var hits: [String] = []
        for responder in expected {
            dispatcher.register("save:", on: responder) { receiver, _ in hits.append(receiver.name) }
        }
        for responder in expected {
            #expect(dispatcher.send("save:", to: nil, from: nil, candidates: candidates))
            dispatcher.unregister("save:", from: responder)
        }
        #expect(hits == expected.map(\.name))
        #expect(!dispatcher.send("save:", to: nil, from: nil, candidates: candidates))
    }

    @Test func handlesCyclesAndDoesNotRetainTargets() {
        let dispatcher = ActionDispatcher()
        let first = Responder("first")
        let other = Responder("other")
        first.next = other
        other.next = first
        let chain = ActionDispatcher.chain(startingAt: first, next: { ($0 as? Responder)?.next })
        #expect(chain.count == 2)

        weak var released: Responder?
        do {
            let target = Responder("temporary")
            released = target
            dispatcher.register("save:", on: target) { _, _ in }
        }
        #expect(released == nil)
    }

    @Test func menuValidationUsesTheResolvedTargetAndDoesNotDispatch() {
        let dispatcher = ActionDispatcher()
        let rejecting = Responder("rejecting")
        let accepting = Responder("accepting")
        let missing = Responder("missing")
        dispatcher.register("save:", on: rejecting) { receiver, _ in receiver.arguments.append(1) }
        dispatcher.register("save:", on: accepting) { receiver, _ in receiver.arguments.append(1) }
        let candidates: [AnyObject] = [rejecting, accepting]
        let validate: (AnyObject) -> Bool = { $0 === accepting }

        #expect(!dispatcher.isEnabled(for: "save:", to: nil, candidates: candidates, validate: validate))
        #expect(dispatcher.isEnabled(for: "save:", to: accepting, candidates: candidates, validate: validate))
        #expect(!dispatcher.isEnabled(for: "save:", to: missing, candidates: candidates, validate: validate))
        #expect(!dispatcher.isEnabled(for: nil, to: nil, candidates: candidates, validate: validate))
        #expect(rejecting.arguments.isEmpty && accepting.arguments.isEmpty)
    }
}
