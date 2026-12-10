import Foundation

/// Generates image URLs for the Cloudflare Worker Image API matching Android `ImageUrlProvider.java`.
enum ImageUrlProvider {
    static func businessImageURL(businessId: String, imageId: String?) -> URL? {
        guard let imageId = imageId?.trimmingCharacters(in: .whitespacesAndNewlines),
              !imageId.isEmpty else {
            return nil
        }
        if imageId.hasPrefix("http://") || imageId.hasPrefix("https://") {
            return URL(string: imageId)
        }
        var components = URLComponents(string: AppConfig.ImageAPI.baseURL)
        components?.path = "/v1/images/\(imageId)"
        components?.queryItems = [
            URLQueryItem(name: "type", value: "BUSINESS"),
            URLQueryItem(name: "ownerId", value: businessId.trimmingCharacters(in: .whitespacesAndNewlines))
        ]
        return components?.url
    }

    static func postImageURL(businessId: String, postId: String, imageId: String?) -> URL? {
        guard let imageId = imageId?.trimmingCharacters(in: .whitespacesAndNewlines),
              !imageId.isEmpty else {
            return nil
        }
        if imageId.hasPrefix("http://") || imageId.hasPrefix("https://") {
            return URL(string: imageId)
        }
        var components = URLComponents(string: AppConfig.ImageAPI.baseURL)
        components?.path = "/v1/images/\(imageId)"
        components?.queryItems = [
            URLQueryItem(name: "type", value: "POST"),
            URLQueryItem(name: "businessId", value: businessId.trimmingCharacters(in: .whitespacesAndNewlines)),
            URLQueryItem(name: "postId", value: postId.trimmingCharacters(in: .whitespacesAndNewlines))
        ]
        return components?.url
    }

    static func profileImageURL(userId: String, imageId: String?) -> URL? {
        guard let imageId = imageId?.trimmingCharacters(in: .whitespacesAndNewlines),
              !imageId.isEmpty else {
            return nil
        }
        if imageId.hasPrefix("http://") || imageId.hasPrefix("https://") {
            return URL(string: imageId)
        }
        var components = URLComponents(string: AppConfig.ImageAPI.baseURL)
        components?.path = "/v1/images/\(imageId)"
        components?.queryItems = [
            URLQueryItem(name: "type", value: "PROFILE"),
            URLQueryItem(name: "ownerId", value: userId.trimmingCharacters(in: .whitespacesAndNewlines))
        ]
        return components?.url
    }
}
