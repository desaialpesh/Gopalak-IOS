import Foundation

/// Centralized backend, storage, and deep-link configuration matching Android repositories.
enum AppConfig {
    enum FirestoreCollections {
        static let users = "users"
        static let businesses = "businesses"
        static let feedPosts = "feed_posts"
        static let likes = "likes"
        static let comments = "comments"
        static let supportTickets = "support_tickets"
    }

    enum RealtimeDBNodes {
        static let promotionalPackages = "promotional_packages"
        static let postStats = "post_stats"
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
}
