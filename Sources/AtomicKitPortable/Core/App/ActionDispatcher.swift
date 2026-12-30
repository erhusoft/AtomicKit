/// Stores action handlers and resolves their recipients on the UI thread.
@MainActor
final class ActionDispatcher {
    struct WindowRoute {
        let window: AnyObject
        let firstResponder: AnyObject?
        let delegate: AnyObject?
    }

    private typealias Handler = @MainActor (Any?) -> Void

    private struct Registration {
        weak var target: AnyObject?
        var handlers: [String: Handler] = [:]
    }

    private var registrations: [ObjectIdentifier: Registration] = [:]

    func register<Target: AnyObject>(
        _ name: String, on target: Target, handler: @escaping @MainActor (Target, Any?) -> Void
    ) {
        registrations = registrations.filter { $0.value.target != nil }
        let id = ObjectIdentifier(target)
        var registration = registrations[id] ?? Registration(target: target)
        registration.handlers[name] = { [weak target] sender in
            if let target { handler(target, sender) }
        }
        registrations[id] = registration
    }

    func unregister(_ name: String, from target: AnyObject) {
        let id = ObjectIdentifier(target)
        guard registrations[id]?.target === target else { return }
        registrations[id]?.handlers.removeValue(forKey: name)
        if registrations[id]?.handlers.isEmpty == true {
            registrations.removeValue(forKey: id)
        }
    }

    private func handler(for name: String, on target: AnyObject) -> Handler? {
        guard let registration = registrations[ObjectIdentifier(target)], registration.target === target else {
            return nil
        }
        return registration.handlers[name]
    }

    func target(for name: String, to target: AnyObject?, candidates: @autoclosure () -> [AnyObject]) -> AnyObject? {
        if let target {
            return handler(for: name, on: target) == nil ? nil : target
        }
        return candidates().first { handler(for: name, on: $0) != nil }
    }

    @discardableResult
    func send(_ name: String, to target: AnyObject?, from sender: Any?, candidates: @autoclosure () -> [AnyObject]) -> Bool {
        guard let recipient = self.target(for: name, to: target, candidates: candidates()),
              let handler = handler(for: name, on: recipient) else { return false }
        handler(sender)
        return true
    }

    func isEnabled(
        for name: String?, to target: AnyObject?, candidates: @autoclosure () -> [AnyObject],
        validate: (AnyObject) -> Bool
    ) -> Bool {
        guard let name, let recipient = self.target(for: name, to: target, candidates: candidates()) else { return false }
        return validate(recipient)
    }

    static func chain(
        startingAt first: AnyObject?, stoppingBefore end: AnyObject? = nil, next: (AnyObject) -> AnyObject?
    ) -> [AnyObject] {
        var result: [AnyObject] = []
        var visited: Set<ObjectIdentifier> = []
        var current = first
        while let responder = current, responder !== end, visited.insert(ObjectIdentifier(responder)).inserted {
            result.append(responder)
            current = next(responder)
        }
        return result
    }

    static func candidates(
        key: WindowRoute?, main: WindowRoute?, application: AnyObject, delegate: AnyObject?,
        next: (AnyObject) -> AnyObject?
    ) -> [AnyObject] {
        var result: [AnyObject] = []
        func append(_ route: WindowRoute) {
            let responders = chain(startingAt: route.firstResponder ?? route.window, stoppingBefore: application, next: next)
            result.append(contentsOf: responders)
            if !responders.contains(where: { $0 === route.window }) {
                result.append(contentsOf: chain(startingAt: route.window, stoppingBefore: application, next: next))
            }
            if let delegate = route.delegate { result.append(delegate) }
        }
        if let key { append(key) }
        if let main, main.window !== key?.window { append(main) }
        result.append(application)
        if let delegate { result.append(delegate) }
        var seen: Set<ObjectIdentifier> = []
        return result.filter { seen.insert(ObjectIdentifier($0)).inserted }
    }
}
