import Foundation

extension PlannedSet {
    public var summary: String {
        let load = loadKg.map { "\(Self.format($0)) kg" } ?? "Bodyweight"
        let rpe = targetRpe.map { " @ RPE \(Self.format($0))" } ?? ""
        let rest = String(format: "%d:%02d", restSeconds / 60, restSeconds % 60)
        return "\(load) × \(repsText(separator: "–"))\(rpe) · rest \(rest)"
    }

    public var spokenSummary: String {
        var parts = [loadKg.map { "\(Self.format($0)) \(Self.plural($0 == 1 ? 1 : 2, "kilogram"))" } ?? "Bodyweight"]
        parts.append(repsText(separator: " to "))
        if let targetRpe { parts.append("RPE \(Self.format(targetRpe))") }
        parts.append("rest \(Self.spokenDuration(restSeconds))")
        return parts.joined(separator: ", ")
    }

    private func repsText(separator: String) -> String {
        let range = repsMin == repsMax ? "\(repsMin)" : "\(repsMin)\(separator)\(repsMax)"
        return "\(range) \(Self.plural(repsMax, "rep"))"
    }

    private static func format(_ value: Double) -> String {
        if let whole = Int(exactly: value) { return String(whole) }
        return "\(value)"
    }

    private static func plural(_ count: Int, _ noun: String) -> String {
        count == 1 ? noun : "\(noun)s"
    }

    private static func spokenDuration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        var parts: [String] = []
        if minutes > 0 { parts.append("\(minutes) \(plural(minutes, "minute"))") }
        if remainder > 0 || minutes == 0 { parts.append("\(remainder) \(plural(remainder, "second"))") }
        return parts.joined(separator: " ")
    }
}

extension Plan {
    public var sessionsByDate: [PlannedSession] {
        sessions.enumerated()
            .sorted { ($0.element.date, $0.offset) < ($1.element.date, $1.offset) }
            .map(\.element)
    }
}

extension PlannedSession {
    public var exerciseCountLabel: String {
        exercises.count == 1 ? "1 exercise" : "\(exercises.count) exercises"
    }

    public var dayLabel: String? {
        IsoWeek.date(fromDay: date).map { PlanDay.format($0, "EEE d MMM") }
    }

    public func isScheduled(on now: Date, timeZone: TimeZone = .current) -> Bool {
        date == PlanDay.format(now, "yyyy-MM-dd", timeZone: timeZone)
    }
}

extension IsoWeek {
    public var savedForLaterMessage: String {
        let calendar = Self.calendar(in: .gmt)
        let monday = calendar.date(
            from: DateComponents(weekday: 2, weekOfYear: week, yearForWeekOfYear: year))
        let start = monday.map { PlanDay.format($0, "EEEE d MMM") } ?? ""
        return "Saved plan for \(self). It shows from \(start)."
    }
}

private enum PlanDay {
    static func format(_ date: Date, _ pattern: String, timeZone: TimeZone = .gmt) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}
