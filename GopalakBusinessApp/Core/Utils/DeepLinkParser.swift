import Foundation

enum DeepLinkParser {
    static func isValidBusinessId(_ raw: String?) -> Bool {
        guard let raw else { return false }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              trimmed.count <= 128,
              !trimmed.contains("/"),
              !trimmed.contains(".."),
              trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
            return false
        }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")
        return trimmed.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    static func businessId(from rawValue: String) -> String? {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), url.scheme != nil {
            guard let extracted = businessId(from: url), isValidBusinessId(extracted) else { return nil }
            return extracted
        }
        return isValidBusinessId(trimmed) ? trimmed : nil
    }

    static func businessId(from url: URL) -> String? {
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        if let id = components?.queryItems?.first(where: { $0.name == "id" })?.value,
           isValidBusinessId(id) {
            return id.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let host = url.host?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if host.lowercased() == "business", url.pathComponents.count >= 2 {
            let id = url.pathComponents[1].trimmingCharacters(in: .whitespacesAndNewlines)
            return isValidBusinessId(id) ? id : nil
        }
        if url.pathComponents.count >= 3, url.pathComponents[1].lowercased() == "business" {
            let id = url.pathComponents[2].trimmingCharacters(in: .whitespacesAndNewlines)
            return isValidBusinessId(id) ? id : nil
        }
        if url.scheme?.lowercased() == AppConfig.DeepLinks.customScheme,
           !host.isEmpty,
           host.lowercased() != "business",
           isValidBusinessId(host) {
            return host
        }
        return nil
    }
}
