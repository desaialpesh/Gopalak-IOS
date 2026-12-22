import SwiftUI
import CoreImage.CIFilterBuiltins

enum QRCodeGenerator {
    private static let posterDarkGreen = UIColor(red: 13.0 / 255.0, green: 59.0 / 255.0, blue: 38.0 / 255.0, alpha: 1.0)
    private static let posterPillBgGreen = UIColor(red: 229.0 / 255.0, green: 238.0 / 255.0, blue: 216.0 / 255.0, alpha: 1.0)
    private static let posterBaseWidth: CGFloat = 682
    private static let posterTargetWidth: CGFloat = 1364
    private static let posterTargetHeight: CGFloat = 2048
    private static let posterTitleCenterY: CGFloat = 272
    private static let posterPillTopY: CGFloat = 304
    private static let posterPillHeight: CGFloat = 38
    private static let posterQRLeftX: CGFloat = 191
    private static let posterQRTopY: CGFloat = 384
    private static let posterQRSize: CGFloat = 306

    /// Generates the canonical deep-link payload encoded in business QR codes,
    /// matching Android (`gopalakbiz://business/<id>`).
    static func businessQRContent(businessId: String) -> String {
        "\(AppConfig.DeepLinks.customScheme)://business/\(businessId)"
    }

    static func generate(from string: String, tintColor: UIColor? = nil) -> UIImage? {
        guard !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        // Match ZXing QRCodeWriter's default error correction level (L).
        filter.correctionLevel = "L"

        guard var outputImage = filter.outputImage else { return nil }
        if let tintColor {
            let colorFilter = CIFilter.falseColor()
            colorFilter.inputImage = outputImage
            colorFilter.color0 = CIColor(color: tintColor)
            colorFilter.color1 = CIColor.white
            if let colored = colorFilter.outputImage {
                outputImage = colored
            }
        }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    /// Generates Android-parity branded standee poster (`1364 x 2048`) using `bg_qr_poster_template`.
    static func generateBusinessPoster(
        businessId: String,
        businessName: String,
        categoryDisplay: String,
        cityDisplay: String,
        fallbackQR: UIImage? = nil
    ) -> UIImage? {
        guard let template = UIImage(named: "bg_qr_poster_template") else {
            return fallbackQR
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let targetSize = CGSize(width: posterTargetWidth, height: posterTargetHeight)
        let scale = posterTargetWidth / posterBaseWidth

        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { ctx in
            template.draw(in: CGRect(origin: .zero, size: targetSize))

            let trimmedName = businessName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedName.isEmpty {
                drawBusinessName(trimmedName, scale: scale)
            }

            let meta = [categoryDisplay, cityDisplay]
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: "  •  ")
            if !meta.isEmpty {
                drawCategoryPill(meta, scale: scale, cgContext: ctx.cgContext)
            }

            if let tintedQR = generate(from: businessQRContent(businessId: businessId), tintColor: posterDarkGreen) ?? fallbackQR {
                let qrRect = CGRect(
                    x: posterQRLeftX * scale,
                    y: posterQRTopY * scale,
                    width: posterQRSize * scale,
                    height: posterQRSize * scale
                )
                ctx.cgContext.saveGState()
                ctx.cgContext.interpolationQuality = .none
                tintedQR.draw(in: qrRect)
                ctx.cgContext.restoreGState()
            }
        }
    }

    private static func drawBusinessName(_ name: String, scale: CGFloat) {
        let maxTextWidth = 500 * scale
        var fontSize = 38 * scale
        var font = UIFont.boldSystemFont(ofSize: fontSize)
        var attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: posterDarkGreen]
        var size = (name as NSString).size(withAttributes: attrs)

        while size.width > maxTextWidth && fontSize > 20 * scale {
            fontSize -= 2 * scale
            font = UIFont.boldSystemFont(ofSize: fontSize)
            attrs[.font] = font
            size = (name as NSString).size(withAttributes: attrs)
        }

        let x = (posterTargetWidth - size.width) / 2
        let y = (posterTitleCenterY * scale) - (size.height / 2)
        (name as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: attrs)
    }

    private static func drawCategoryPill(_ meta: String, scale: CGFloat, cgContext: CGContext) {
        let maxTextWidth = 460 * scale
        var fontSize = 21 * scale
        var font = UIFont.boldSystemFont(ofSize: fontSize)
        var attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: posterDarkGreen]
        var size = (meta as NSString).size(withAttributes: attrs)

        while size.width > maxTextWidth && fontSize > 13 * scale {
            fontSize -= 1 * scale
            font = UIFont.boldSystemFont(ofSize: fontSize)
            attrs[.font] = font
            size = (meta as NSString).size(withAttributes: attrs)
        }

        let pillWidth = size.width + 48 * scale
        let pillHeight = posterPillHeight * scale
        let pillLeft = (posterTargetWidth - pillWidth) / 2
        let pillTop = posterPillTopY * scale
        let pillRect = CGRect(x: pillLeft, y: pillTop, width: pillWidth, height: pillHeight)

        cgContext.saveGState()
        cgContext.setFillColor(posterPillBgGreen.cgColor)
        let path = UIBezierPath(roundedRect: pillRect, cornerRadius: pillHeight / 2)
        cgContext.addPath(path.cgPath)
        cgContext.fillPath()
        cgContext.restoreGState()

        let textX = (posterTargetWidth - size.width) / 2
        let textY = pillTop + (pillHeight - size.height) / 2
        (meta as NSString).draw(at: CGPoint(x: textX, y: textY), withAttributes: attrs)
    }
}
