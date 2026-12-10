import Foundation

struct SupportTicket: Codable, Identifiable, Sendable {
    static let typeBug = "bug"
    static let typeFeature = "feature"
    static let typeListing = "listing"
    static let typeOther = "other"

    static let statusOpen = "open"
    static let statusInProgress = "in_progress"
    static let statusResolved = "resolved"

    var ticketId: String
    var userId: String
    var userName: String
    var requestType: String
    var subject: String
    var description: String
    var status: String
    var isPublic: Bool
    var createdAt: Int64

    var id: String { ticketId }

    init(
        ticketId: String,
        userId: String,
        userName: String,
        requestType: String,
        subject: String,
        description: String,
        status: String = SupportTicket.statusOpen,
        createdAt: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    ) {
        self.ticketId = ticketId
        self.userId = userId
        self.userName = userName
        self.requestType = requestType
        self.subject = subject
        self.description = description
        self.status = status
        self.isPublic = requestType == Self.typeBug || requestType == Self.typeFeature
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ticketId = try c.decodeIfPresent(String.self, forKey: .ticketId) ?? ""
        userId = try c.decodeIfPresent(String.self, forKey: .userId) ?? ""
        userName = try c.decodeIfPresent(String.self, forKey: .userName) ?? ""
        requestType = try c.decodeIfPresent(String.self, forKey: .requestType) ?? Self.typeOther
        subject = try c.decodeIfPresent(String.self, forKey: .subject) ?? ""
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? Self.statusOpen
        isPublic = try c.decodeIfPresent(Bool.self, forKey: .isPublic) ?? false
        createdAt = try c.decodeIfPresent(Int64.self, forKey: .createdAt) ?? 0
    }
}
