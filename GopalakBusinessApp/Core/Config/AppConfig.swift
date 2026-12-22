import Foundation

/// Centralized backend, storage, and deep-link configuration matching Android repositories.
enum AppConfig {
    enum FirestoreCollections {
        static let users = "users"
        static let userDirectory = "user_directory"
        static let businesses = "businesses"
        static let feedPosts = "feed_posts"
        static let likes = "likes"
        static let comments = "comments"
        static let supportTickets = "support_tickets"
        static let contentReports = "content_reports"
        static let reviews = "reviews"
    }

    enum RealtimeDBNodes {
        static let postStats = "post_stats"
        static let businessStats = "business_stats"
    }

    enum ImageAPI {
        static let baseURL = "https://gopalak-image-api.ranjyaalpesh.workers.dev/"
    }

    enum DeepLinks {
        static let customScheme = "gopalakbiz"
        static let webHosts = [
            "gopalak-business-app-prod.web.app",
            "gopalak-business-app-prod.firebaseapp.com"
        ]
    }

    enum Defaults {
        static let fallbackCity = "Deesa"
        static let featuredLimit = 5
    }

    enum Contact {
        static let adminWhatsAppNumber = "917878784175"
        static let supportPhone = "7878784175"
        static let supportEmail = "programmer.alpesh@gmail.com"
        static let privacyPolicyURL = "https://gopalak-business-app-prod.web.app/privacy-policy"
        static let termsURL = "https://gopalak-business-app-prod.web.app/terms"
    }

    enum Maps {
        static var apiKey: String {
            guard let path = Bundle.main.path(forResource: "Secrets", ofType: "plist"),
                  let dict = NSDictionary(contentsOfFile: path),
                  let key = dict["MAPS_API_KEY"] as? String else {
                return ""
            }
            return key
        }
    }
}
