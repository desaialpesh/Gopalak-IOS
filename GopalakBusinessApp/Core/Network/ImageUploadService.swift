import Foundation
import UIKit

enum ImageUploadError: Error, Sendable {
    case invalidURL
    case compressionFailed
    case httpError(Int)
    case serverRejected(String)
}

/// Uploads compressed JPEG images to the Cloudflare Worker Image API (`POST v1/images`),
/// matching Android `ImageRepository.java` request fields and response decoding.
final class ImageUploadService: Sendable {
    struct UploadResponse: Decodable {
        struct ImageItem: Decodable {
            let id: String?
            let success: Bool?
        }

        let success: Bool?
        let images: [ImageItem]?
        let imageIds: [String]?
        let id: String?
        let error: String?
    }

    func uploadImages(
        _ images: [UIImage],
        type: String,
        ownerId: String,
        businessId: String? = nil,
        postId: String? = nil
    ) async throws -> [String] {
        guard !images.isEmpty else { return [] }
        guard let url = URL(string: AppConfig.ImageAPI.baseURL + "v1/images") else {
            throw ImageUploadError.invalidURL
        }

        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        func appendField(name: String, value: String) {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }

        appendField(name: "type", value: type)
        let cleanOwner = ownerId.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanOwner.isEmpty {
            appendField(name: "ownerId", value: cleanOwner)
        }
        if let businessId, !businessId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            appendField(name: "businessId", value: businessId.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        if let postId, !postId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            appendField(name: "postId", value: postId.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        var compressedCount = 0
        for (index, img) in images.enumerated() {
            guard let jpeg = ImageCompressor.compress(img) else { continue }
            compressedCount += 1
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"images\"; filename=\"image_\(index).jpg\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
            body.append(jpeg)
            body.append("\r\n".data(using: .utf8)!)
        }
        guard compressedCount > 0 else {
            throw ImageUploadError.compressionFailed
        }
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ImageUploadError.httpError(-1)
        }
        guard (200...299).contains(http.statusCode) else {
            throw ImageUploadError.httpError(http.statusCode)
        }
        return try Self.decodeSuccessfulIds(from: data)
    }

    static func decodeSuccessfulIds(from data: Data) throws -> [String] {
        guard let decoded = try? JSONDecoder().decode(UploadResponse.self, from: data) else {
            throw ImageUploadError.serverRejected("Invalid upload response")
        }
        if let items = decoded.images {
            let ids = items.compactMap { item -> String? in
                guard item.success != false, let id = item.id, !id.isEmpty else { return nil }
                return id
            }
            if !ids.isEmpty {
                return ids
            }
        }
        if let ids = decoded.imageIds, !ids.isEmpty {
            return ids
        }
        if let single = decoded.id, !single.isEmpty {
            return [single]
        }
        throw ImageUploadError.serverRejected(decoded.error ?? "Upload failed on server")
    }
}
