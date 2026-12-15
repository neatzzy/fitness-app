import FitnessCore
import Foundation
import Testing

private func date(_ iso: String) -> Date {
    ISO8601DateFormatter().date(from: iso)!
}

@Test func parsesAndFormats() {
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
])
func rejectsMalformed(_ s: String) { #expect(IsoWeek(s) == nil) }

@Test func weekOfDateAtYearBoundaries() {
    let utc = TimeZone(identifier: "UTC")!
    #expect(IsoWeek(containing: date("2026-12-31T12:00:00Z"), timeZone: utc).description == "2026-W53")
    #expect(IsoWeek(containing: date("2027-01-03T12:00:00Z"), timeZone: utc).description == "2026-W53")
    #expect(IsoWeek(containing: date("2027-01-04T12:00:00Z"), timeZone: utc).description == "2027-W01")
    #expect(IsoWeek(containing: date("2024-12-30T12:00:00Z"), timeZone: utc).description == "2025-W01")
}

@Test func weekUsesLocalTimeZone() {
    let instant = date("2026-12-20T23:30:00-03:00")
    #expect(
        IsoWeek(containing: instant, timeZone: TimeZone(identifier: "America/Sao_Paulo")!).description == "2026-W51")
    #expect(IsoWeek(containing: instant, timeZone: TimeZone(identifier: "UTC")!).description == "2026-W52")
}
