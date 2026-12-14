import Foundation
import Testing
@testable import DPIManager

/// The fixtures in Fixtures/ were generated independently in Python
/// (struct.pack + plistlib). Both sides are parsed with Apple's decoder,
/// which is what WindowServer uses.
struct DisplayOverrideTests {

    private static func fixture(_ name: String) throws -> NSDictionary {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/\(name)")
        return try parse(Data(contentsOf: url))
    }

    private static func parse(_ data: Data) throws -> NSDictionary {
        try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? NSDictionary)
    }

    @Test func dellPresetMatchesFixture() throws {
        let override = DisplayOverride(
            vendorID: 0x10AC,
            productID: 0xA132,
            sizes: try DisplayManager.parseResolutions("3440x1440"),
            targetDefaultPPMM: 10.0699301
        )
        #expect(try Self.parse(override.xmlData()) == Self.fixture("dell-preset-3440x1440.plist"))
    }

    @Test func dellCustomSizesMatchFixture() throws {
        let override = DisplayOverride(
            vendorID: 0x10AC,
            productID: 0xA132,
            sizes: try DisplayManager.parseResolutions("2560x1080, 2752x1152 2838x1188,2924x1224 3010x1260"),
            targetDefaultPPMM: 10.0699301
        )
        #expect(try Self.parse(override.xmlData()) == Self.fixture("dell.plist"))
    }

    @Test func entriesAreBigEndianWidthHeightFlags() {
        let override = DisplayOverride(vendorID: 1, productID: 2, sizes: [PixelSize(width: 1600, height: 900)])
        #expect(override.scaleResolutions == [
            Data([0, 0, 0x0C, 0x80, 0, 0, 0x07, 0x08]),
            Data([0, 0, 0x0C, 0x80, 0, 0, 0x07, 0x08, 0, 0, 0, 0x04, 0, 0x80, 0, 0]),
        ])
    }

    @Test func rejectsInvalidCustomResolution() {
        #expect(throws: (any Error).self) { try DisplayManager.parseResolutions("1920x") }
    }
}
