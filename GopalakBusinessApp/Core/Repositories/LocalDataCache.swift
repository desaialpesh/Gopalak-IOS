import Foundation

/// Centralized offline-first memory + disk JSON cache with long TTLs to minimize Firestore reads.
enum CacheTTL {
    /// 7 days for the signed-in user's own businesses (invalidated on local create/edit/delete or pull-to-refresh).
    static let myBusinesses: TimeInterval = 7 * 24 * 60 * 60
    /// 24 hours for the approved business directory.
    static let approvedBusinesses: TimeInterval = 24 * 60 * 60
    /// 24 hours for support tickets.
    static let supportTickets: TimeInterval = 24 * 60 * 60
    /// 12 hours for business reviews.
    static let businessReviews: TimeInterval = 12 * 60 * 60
    /// 2 hours for social feed posts and owner posts.
    static let feedPosts: TimeInterval = 2 * 60 * 60
}

actor LocalDataCache {
    static let shared = LocalDataCache()

    private struct DiskEnvelope: Codable {
        let savedAt: Date
        let payload: Data
    }

    private struct MemoryEntry {
        let savedAt: Date
        let payload: Data
    }

    private var memory: [String: MemoryEntry] = [:]
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private var cacheDirectory: URL? {
        guard let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        let dir = base.appendingPathComponent("GopalakOfflineCache", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func load<T: Decodable>(_ key: String, as type: T.Type, ttl: TimeInterval) -> T? {
        let now = Date()
        if let mem = memory[key], now.timeIntervalSince(mem.savedAt) < ttl,
           let decoded = try? decoder.decode(T.self, from: mem.payload) {
            return decoded
        }

        guard let url = fileURL(for: key),
              let data = try? Data(contentsOf: url),
              let envelope = try? decoder.decode(DiskEnvelope.self, from: data),
              now.timeIntervalSince(envelope.savedAt) < ttl,
              let decoded = try? decoder.decode(T.self, from: envelope.payload) else {
            return nil
        }

        memory[key] = MemoryEntry(savedAt: envelope.savedAt, payload: envelope.payload)
        return decoded
    }

    /// Returns cached data even if expired, for offline fallback when network requests fail.
    func loadStale<T: Decodable>(_ key: String, as type: T.Type) -> T? {
        if let mem = memory[key],
           let decoded = try? decoder.decode(T.self, from: mem.payload) {
            return decoded
        }
        guard let url = fileURL(for: key),
              let data = try? Data(contentsOf: url),
              let envelope = try? decoder.decode(DiskEnvelope.self, from: data),
              let decoded = try? decoder.decode(T.self, from: envelope.payload) else {
            return nil
        }
        memory[key] = MemoryEntry(savedAt: envelope.savedAt, payload: envelope.payload)
        return decoded
    }

    func save<T: Encodable>(_ key: String, value: T) {
        guard let payload = try? encoder.encode(value) else { return }
        let now = Date()
        memory[key] = MemoryEntry(savedAt: now, payload: payload)

        guard let url = fileURL(for: key),
              let diskData = try? encoder.encode(DiskEnvelope(savedAt: now, payload: payload)) else {
            return
        }
        try? diskData.write(to: url, options: .atomic)
    }

    func invalidate(_ key: String) {
        memory.removeValue(forKey: key)
        if let url = fileURL(for: key) {
            try? FileManager.default.removeItem(at: url)
        }
    }

    func invalidatePrefix(_ prefix: String) {
        let safePrefix = sanitizeKey(prefix)
        for key in memory.keys where key.hasPrefix(prefix) {
            memory.removeValue(forKey: key)
        }
        guard let dir = cacheDirectory,
              let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else {
            return
        }
        for file in files where file.lastPathComponent.hasPrefix(safePrefix) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func fileURL(for key: String) -> URL? {
        cacheDirectory?.appendingPathComponent("\(sanitizeKey(key)).json")
    }

    private func sanitizeKey(_ key: String) -> String {
        key.replacingOccurrences(of: "[^a-zA-Z0-9_-]", with: "_", options: .regularExpression)
    }
}
