import SwiftUI
import CoreImage.CIFilterBuiltins

enum QRCodeGenerator {
    /// Generates the canonical deep-link payload encoded in business QR codes,
    /// matching Android (`gopalakbiz://business/<id>`).
    static func businessQRContent(businessId: String) -> String {
        "\(AppConfig.DeepLinks.customScheme)://business/\(businessId)"
    }

    static func generate(from string: String) -> UIImage? {
        guard !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        // Match ZXing QRCodeWriter's default error correction level (L).
        filter.correctionLevel = "L"

        guard let outputImage = filter.outputImage else { return nil }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
