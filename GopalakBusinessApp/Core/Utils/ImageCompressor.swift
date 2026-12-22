import UIKit

/// Downscales and compresses UIImage to JPEG data before uploading to Cloudflare R2.
enum ImageCompressor {
    static func compress(
        _ image: UIImage,
        maxDimension: CGFloat = 1280,
        maxBytes: Int = 350_000
    ) -> Data? {
        let resized = resizeIfNeeded(image, maxDimension: maxDimension)
        var quality: CGFloat = 0.8
        var data = resized.jpegData(compressionQuality: quality)

        while let current = data, current.count > maxBytes, quality > 0.35 {
            quality -= 0.12
            data = resized.jpegData(compressionQuality: quality)
        }
        return data
    }

    private static func resizeIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }

        let scale = maxDimension / longest
        let targetSize = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
}
