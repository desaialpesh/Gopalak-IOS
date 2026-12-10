import Foundation
import UIKit

/// Uploads compressed JPEG images to the Cloudflare Worker Image API (`POST v1/images`).
final class ImageUploadService: Sendable {
    struct UploadResponse: Decodable {
        let success: Bool?
        let imageIds: [String]?
        let id: String?
    }

    func uploadImages(
        _ images: [UIImage],
        type: String,
        ownerId: String,
        postId: String? = nil
    ) async throws -> [String] {
        guard !images.isEmpty,
              let url = URL(string: AppConfig.ImageAPI.baseURL + "v1/images") else {
            return []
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
        appendField(name: "ownerId", value: ownerId)
        if let postId, !postId.isEmpty {
            appendField(name: "postId", value: postId)
        }

        for (index, img) in images.enumerated() {
            guard let jpeg = img.jpegData(compressionQuality: 0.75) else { continue }
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"images\"; filename=\"image_\(index).jpg\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
            body.append(jpeg)
            body.append("\r\n".data(using: .utf8)!)
        }
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            return []
        }
        let decoded = try? JSONDecoder().decode(UploadResponse.self, from: data)
        if let ids = decoded?.imageIds, !ids.isEmpty {
            return ids
        }
        if let single = decoded?.id, !single.isEmpty {
            return [single]
        }
        return []
    }
}
