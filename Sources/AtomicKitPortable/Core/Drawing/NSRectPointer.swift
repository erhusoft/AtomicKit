#if !canImport(AppKit)
import Foundation

/// A mutable pointer to a rectangle passed to a view callback.
public typealias NSRectPointer = UnsafeMutablePointer<NSRect>
#endif
