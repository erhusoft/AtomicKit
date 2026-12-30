import Foundation

/// Registro de las piezas de AppKit que AtomicKit todavía no hace en esta plataforma.
///
/// Los cascarones (miembros con la firma de AppKit que aún no hacen nada) llaman a
/// ``note(_:)`` la primera vez que se usan, para que quede en stderr qué falta implementar.
enum AtomicKitPending {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var noted: Set<String> = []

    /// Writes one warning to stderr the first time an API is used on this platform.
    static func note(_ api: StaticString) {
        let key = api.description
        lock.lock()
        let first = noted.insert(key).inserted
        lock.unlock()
        if first {
            // Use the throwing overload so GUI apps without an attached stderr handle (Windows /SUBSYSTEM:WINDOWS)
            // never trap in swiftCore.dll when logging a pending API notice.
            try? FileHandle.standardError.write(contentsOf: Data("AtomicKit: \(key) is pending on this platform.\n".utf8))
        }
    }
}
