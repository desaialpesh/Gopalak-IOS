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
        let host = url.host?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if host.lowercased() == "business", url.pathComponents.count >= 2 {
            let id = url.pathComponents[1].trimmingCharacters(in: .whitespacesAndNewlines)
            return id.isEmpty ? nil : id
        }
        if url.pathComponents.count >= 3, url.pathComponents[1].lowercased() == "business" {
            let id = url.pathComponents[2].trimmingCharacters(in: .whitespacesAndNewlines)
            return id.isEmpty ? nil : id
        }
        if url.scheme?.lowercased() == AppConfig.DeepLinks.customScheme,
           !host.isEmpty,
           host.lowercased() != "business" {
            return host
        }
        return nil
    }
}
