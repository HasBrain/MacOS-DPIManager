import Foundation

struct Display: Identifiable, Hashable {
    let id: String
    let index: Int
    let vendorID: String
    let productID: String
    let name: String
    var isAppleSilicon: Bool
    let nativeSize: PixelSize?

    var description: String {
        "\(name) (\(vendorID):\(productID))"
    }
}
