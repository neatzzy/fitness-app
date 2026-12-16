import FitnessCore
import Foundation
import Testing

private func date(_ iso: String) throws -> Date {
    try #require(ISO8601DateFormatter().date(from: iso))
}

@Test func parsesAndFormats() throws {
    let w = IsoWeek("2026-W52")
    #expect(w?.year == 2026 && w?.week == 52)
    #expect(IsoWeek("2027-W01")?.description == "2027-W01")
}

@Test func knowsWeek53Years() {
    #expect(IsoWeek("2026-W53") != nil)
    #expect(IsoWeek("2025-W53") == nil)
}

@Test(arguments: [
    "2026-w52", " 2026-W52", "2026-W00", "2026-W5", "26-W52", "2026-W52 ", "", "2026-W54", "2026-W52\n", "٢٠٢٦-W٥٢",
    "0000-W01",
])
func rejectsMalformed(_ s: String) { #expect(IsoWeek(s) == nil) }

@Test func weekOfDateAtYearBoundaries() throws {
    let utc = try #require(TimeZone(identifier: "UTC"))
    #expect(IsoWeek(containing: try date("2026-12-31T12:00:00Z"), timeZone: utc).description == "2026-W53")
    #expect(IsoWeek(containing: try date("2027-01-03T12:00:00Z"), timeZone: utc).description == "2026-W53")
    #expect(IsoWeek(containing: try date("2027-01-04T12:00:00Z"), timeZone: utc).description == "2027-W01")
    #expect(IsoWeek(containing: try date("2024-12-30T12:00:00Z"), timeZone: utc).description == "2025-W01")
}

@Test func weekUsesLocalTimeZone() throws {
    let instant = try date("2026-12-20T23:30:00-03:00")
    let saoPaulo = try #require(TimeZone(identifier: "America/Sao_Paulo"))
    let utc = try #require(TimeZone(identifier: "UTC"))
    #expect(IsoWeek(containing: instant, timeZone: saoPaulo).description == "2026-W51")
    #expect(IsoWeek(containing: instant, timeZone: utc).description == "2026-W52")
}

@Test func ordersChronologically() throws {
    let a = try #require(IsoWeek("2026-W52"))
    let b = try #require(IsoWeek("2027-W01"))
    #expect(a < b && !(b < a))
}

@Test func containsCalendarDay() throws {
    let w53 = try #require(IsoWeek("2026-W53"))
    #expect(w53.contains(day: "2026-12-28") == true)
    #expect(w53.contains(day: "2027-01-03") == true)
    #expect(w53.contains(day: "2027-01-04") == false)
    #expect(w53.contains(day: "2026-13-01") == nil)
    #expect(w53.contains(day: "2026-02-30") == nil)
    #expect(w53.contains(day: "26-12-28") == nil)
}
