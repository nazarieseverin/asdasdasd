import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

enum BarcodeGenerator {
    private static let context = CIContext()

    /// Renders a crisp Code 128 barcode identical to Apple's `*#06#` Device Info sheet.
    static func code128Image(from string: String, width: CGFloat = 680, height: CGFloat = 110) -> UIImage? {
        guard !string.isEmpty else { return nil }
        let filter = CIFilter.code128BarcodeGenerator()
        filter.message = Data(string.utf8)
        filter.quietSpace = 8

        guard let outputImage = filter.outputImage else { return nil }
        let extent = outputImage.extent
        guard extent.width > 0, extent.height > 0 else { return nil }

        let scaleX = width / extent.width
        let scaleY = height / extent.height
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
