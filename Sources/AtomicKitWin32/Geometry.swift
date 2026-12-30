// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import AtomicKitPortable

// Foundation has its own NSPoint, NSSize and NSRect on Windows; in this module they are the ones of AtomicKit, as in
// AtomicKitPortable.
typealias NSPoint = AtomicKitPortable.NSPoint
typealias NSSize = AtomicKitPortable.NSSize
typealias NSRect = AtomicKitPortable.NSRect
#endif
