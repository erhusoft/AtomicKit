// SPDX-License-Identifier: Apache-2.0
import Foundation

/// A space of colors (`AppKit.NSColorSpace`). The colors of AtomicKit are all in sRGB.
public final class NSColorSpace: NSObject, @unchecked Sendable {
    /// The name the system gives the space.
    public let localizedName: String?

    private init(name: String) { localizedName = name }

    public static let sRGB = NSColorSpace(name: "sRGB IEC61966-2.1")
    public static let extendedSRGB = NSColorSpace(name: "Extended sRGB")
    public static let genericRGB = NSColorSpace(name: "Generic RGB")
    public static let deviceRGB = NSColorSpace(name: "Device RGB")
    public static let displayP3 = NSColorSpace(name: "Display P3")
}

extension NSColor {
    /// The color in `space` (`AppKit.NSColor.usingColorSpace(_:)`). They are all in sRGB here, so it is the same color.
    public func usingColorSpace(_ space: NSColorSpace) -> NSColor? { self }
}
