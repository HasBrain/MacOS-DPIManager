import Foundation

/// A width × height in pixels.
struct PixelSize: Hashable {
    let width: UInt32
    let height: UInt32
}

/// The contents of a display override file
/// (/Library/Displays/Contents/Resources/Overrides/DisplayVendorID-<hex>/DisplayProductID-<hex>).
struct DisplayOverride {
    /// How each size is written to `scale-resolutions`: the size multiplied by
    /// `scale` (2 = HiDPI backing store), followed by optional 32-bit flag words.
    struct Variant: Hashable {
        let scale: UInt32
        let flags: [UInt32]
    }

    /// The two entries per size that DPIManager has always installed, as macOS
    /// actually decodes them from files written by earlier versions.
    static let defaultVariants = [
        Variant(scale: 2, flags: []),
        Variant(scale: 2, flags: [0x0000_0004, 0x0080_0000]),
    ]

    let vendorID: UInt32
    let productID: UInt32
    let sizes: [PixelSize]
    var variants = defaultVariants
    var targetDefaultPPMM: Double?

    /// `scale-resolutions` entries: big-endian UInt32 width, height, then flags.
    var scaleResolutions: [Data] {
        sizes.flatMap { size in
            variants.map { variant in
                Self.bigEndianData([size.width * variant.scale, size.height * variant.scale] + variant.flags)
            }
        }
    }

    var propertyList: [String: Any] {
        var plist: [String: Any] = [
            "DisplayVendorID": vendorID,
            "DisplayProductID": productID,
            "scale-resolutions": scaleResolutions,
        ]
        if let targetDefaultPPMM {
            plist["target-default-ppmm"] = targetDefaultPPMM
        }
        return plist
    }

    func xmlData() throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: propertyList, format: .xml, options: 0)
    }

    private static func bigEndianData(_ values: [UInt32]) -> Data {
        values.reduce(into: Data()) { data, value in
            withUnsafeBytes(of: value.bigEndian) { data.append(contentsOf: $0) }
        }
    }
}
