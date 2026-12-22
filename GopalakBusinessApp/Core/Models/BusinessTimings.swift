import Foundation

/// Structured weekly office & store timings matching Android `BusinessTimings.java`.
struct BusinessTimings: Codable, Hashable, Sendable {
    var monFriStart: String
    var monFriEnd: String
    var monFriClosed: Bool

    var satStart: String
    var satEnd: String
    var satClosed: Bool

    var sunStart: String
    var sunEnd: String
    var sunClosed: Bool

    init(
        monFriStart: String = "9:00 AM",
        monFriEnd: String = "7:00 PM",
        monFriClosed: Bool = false,
        satStart: String = "9:30 AM",
        satEnd: String = "2:00 PM",
        satClosed: Bool = false,
        sunStart: String = "10:00 AM",
        sunEnd: String = "2:00 PM",
        sunClosed: Bool = true
    ) {
        self.monFriStart = monFriStart
        self.monFriEnd = monFriEnd
        self.monFriClosed = monFriClosed
        self.satStart = satStart
        self.satEnd = satEnd
        self.satClosed = satClosed
        self.sunStart = sunStart
        self.sunEnd = sunEnd
        self.sunClosed = sunClosed
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        monFriStart = try c.decodeIfPresent(String.self, forKey: .monFriStart) ?? "9:00 AM"
        monFriEnd = try c.decodeIfPresent(String.self, forKey: .monFriEnd) ?? "7:00 PM"
        monFriClosed = try c.decodeIfPresent(Bool.self, forKey: .monFriClosed) ?? false
        satStart = try c.decodeIfPresent(String.self, forKey: .satStart) ?? "9:30 AM"
        satEnd = try c.decodeIfPresent(String.self, forKey: .satEnd) ?? "2:00 PM"
        satClosed = try c.decodeIfPresent(Bool.self, forKey: .satClosed) ?? false
        sunStart = try c.decodeIfPresent(String.self, forKey: .sunStart) ?? "10:00 AM"
        sunEnd = try c.decodeIfPresent(String.self, forKey: .sunEnd) ?? "2:00 PM"
        sunClosed = try c.decodeIfPresent(Bool.self, forKey: .sunClosed) ?? true
    }

    func toDisplaySummary() -> String {
        let mf = monFriClosed ? "Closed" : "\(monFriStart) – \(monFriEnd)"
        let sat = satClosed ? "Closed" : "\(satStart) – \(satEnd)"
        let sun = sunClosed ? "Closed" : "\(sunStart) – \(sunEnd)"
        return "Mon–Fri: \(mf) • Sat: \(sat) • Sun: \(sun)"
    }

    var firestoreDictionary: [String: Any] {
        [
            "monFriStart": monFriStart,
            "monFriEnd": monFriEnd,
            "monFriClosed": monFriClosed,
            "satStart": satStart,
            "satEnd": satEnd,
            "satClosed": satClosed,
            "sunStart": sunStart,
            "sunEnd": sunEnd,
            "sunClosed": sunClosed
        ]
    }

    // MARK: - Time String <-> Date Helpers

    private static let formatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "h:mm a"
        return df
    }()

    static func date(from timeString: String, fallback: String) -> Date {
        formatter.date(from: timeString.trimmingCharacters(in: .whitespacesAndNewlines))
            ?? formatter.date(from: fallback)
            ?? Date()
    }

    static func string(from date: Date) -> String {
        formatter.string(from: date)
    }
}
