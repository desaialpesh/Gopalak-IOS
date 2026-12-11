import Foundation

enum DeepLinkParser {
    static func businessId(from rawValue: String) -> String? {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), url.scheme != nil {
            return businessId(from: url) ?? trimmed
        }
        return trimmed
    }

    static func businessId(from url: URL) -> String? {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        if let id = components?.queryItems?.first(where: { $0.name == "id" })?.value, !id.isEmpty {
            return id
        }
        if url.host == "business", url.pathComponents.count >= 2 {
            return url.pathComponents[1]
        }
        if url.pathComponents.count >= 3, url.pathComponents[1] == "business" {
            return url.pathComponents[2]
        }
        return nil
    }
}
