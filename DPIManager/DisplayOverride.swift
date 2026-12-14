import Foundation

/// A width × height in pixels.
struct PixelSize: Hashable {
    let width: UInt32
    let height: UInt32

    var area: UInt64 { UInt64(width) * UInt64(height) }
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
    /// The panel's native resolution. Without it macOS may guess a different
    /// native size and offer HiDPI modes of the wrong aspect ratio.
    var nativeSize: PixelSize?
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
        if let nativeSize {
            plist["DisplayPixelDimensions"] = Self.bigEndianData([nativeSize.width, nativeSize.height])
        }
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

/// The fields DPIManager needs from the base block of a display's EDID.
struct EDID {
    /// IDs as CGDisplayVendorNumber, CGDisplayModelNumber and CGDisplaySerialNumber report them.
    let vendorID: UInt32
    let productID: UInt32
    let serialNumber: UInt32
    /// The active size of the first detailed timing, which EDID defines as the
    /// preferred timing (the panel's native resolution). Nil when that slot holds
    /// a display descriptor. Its 12-bit fields can't describe sizes above 4095.
    let preferredSize: PixelSize?

    init?(_ data: Data) {
        let bytes = [UInt8](data)
        guard bytes.count >= 128, bytes.starts(with: [0x00, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x00]) else {
            return nil
        }
        vendorID = UInt32(bytes[8]) << 8 | UInt32(bytes[9])
        productID = UInt32(bytes[11]) << 8 | UInt32(bytes[10])
        serialNumber = UInt32(bytes[15]) << 24 | UInt32(bytes[14]) << 16 | UInt32(bytes[13]) << 8 | UInt32(bytes[12])

        let dtd = Array(bytes[54..<72])
        let pixelClock = UInt32(dtd[1]) << 8 | UInt32(dtd[0])
        let width = UInt32(dtd[4] >> 4) << 8 | UInt32(dtd[2])
        let height = UInt32(dtd[7] >> 4) << 8 | UInt32(dtd[5])
        preferredSize = pixelClock != 0 && width > 0 && height > 0 ? PixelSize(width: width, height: height) : nil
    }
}
