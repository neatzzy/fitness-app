import Foundation

public struct IsoWeek: Hashable, Sendable, CustomStringConvertible {
    public let year: Int
    public let week: Int

    public init?(_ string: String) {
        guard let match = string.wholeMatch(of: /(\d{4})-W(\d{2})/),
              let year = Int(match.1),
              let week = Int(match.2),
              (1...Self.weeksIn(year: year)).contains(week)
        else { return nil }
        self.year = year
        self.week = week
    }

    public init(containing date: Date, timeZone: TimeZone = .current) {
        let parts = Self.calendar(in: timeZone).dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        self.year = parts.yearForWeekOfYear!
        self.week = parts.weekOfYear!
    }

    public var description: String {
        String(format: "%04d-W%02d", year, week)
    }

    private static func calendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone
        return calendar
    }

    private static func weeksIn(year: Int) -> Int {
        let calendar = calendar(in: TimeZone(identifier: "UTC")!)
        let dec28 = calendar.date(from: DateComponents(year: year, month: 12, day: 28))!
        return calendar.component(.weekOfYear, from: dec28)
    }
}
