import Foundation

public struct IsoWeek: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let week: Int

    public init?(_ string: String) {
        guard let match = string.wholeMatch(of: /([0-9]{4})-W([0-9]{2})/),
            let year = Int(match.1),
            let week = Int(match.2),
            year >= 1,
            let weeksInYear = Self.weeksIn(year: year),
            (1...weeksInYear).contains(week)
        else { return nil }
        self.year = year
        self.week = week
    }

    public init(containing date: Date, timeZone: TimeZone = .current) {
        let calendar = Self.calendar(in: timeZone)
        self.year = calendar.component(.yearForWeekOfYear, from: date)
        self.week = calendar.component(.weekOfYear, from: date)
    }

    public static func < (lhs: IsoWeek, rhs: IsoWeek) -> Bool {
        (lhs.year, lhs.week) < (rhs.year, rhs.week)
    }

    public func contains(day: String) -> Bool? {
        guard let date = Self.date(fromDay: day) else { return nil }
        return IsoWeek(containing: date, timeZone: .gmt) == self
    }

    static func date(fromDay day: String) -> Date? {
        guard let match = day.wholeMatch(of: /([0-9]{4})-([0-9]{2})-([0-9]{2})/),
            let year = Int(match.1), let month = Int(match.2), let dayOfMonth = Int(match.3)
        else { return nil }
        let calendar = Self.calendar(in: .gmt)
        let components = DateComponents(year: year, month: month, day: dayOfMonth)
        guard let date = calendar.date(from: components),
            calendar.dateComponents([.year, .month, .day], from: date) == components
        else { return nil }
        return date
    }

    public var description: String {
        String(format: "%04d-W%02d", year, week)
    }

    static func calendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone
        return calendar
    }

    private static func weeksIn(year: Int) -> Int? {
        let calendar = calendar(in: .gmt)
        guard let dec28 = calendar.date(from: DateComponents(year: year, month: 12, day: 28)) else { return nil }
        return calendar.component(.weekOfYear, from: dec28)
    }
}
