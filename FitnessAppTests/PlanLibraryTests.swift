import FitnessCore
import Foundation
import SwiftData
import Testing

@testable import FitnessApp

@MainActor
@Suite struct PlanLibraryTests {
    private let w51: IsoWeek
    private let w52: IsoWeek

    init() throws {
        w51 = try #require(IsoWeek("2026-W51"))
        w52 = try #require(IsoWeek("2026-W52"))
    }

    @Test func planSurvivesReopeningTheStore() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = ModelConfiguration(url: folder.appending(path: "plans.store"))

        let writer = PlanLibrary(context: ModelContext(try ModelContainer(for: StoredPlan.self, configurations: store)))
        #expect(writer.paste(plan("2026-W51", day: "2026-12-14", title: "Upper A"), currentWeek: w51) == .showing)

        let reader = PlanLibrary(context: ModelContext(try ModelContainer(for: StoredPlan.self, configurations: store)))
        #expect(try reader.plan(for: w51)?.sessions.map(\.title) == ["Upper A"])
    }

    @Test func pasteReplacesOnlyItsOwnWeek() throws {
        let library = try inMemoryLibrary()
        #expect(library.paste(plan("2026-W51", day: "2026-12-14", title: "Upper A"), currentWeek: w51) == .showing)
        #expect(
            library.paste(plan("2026-W52", day: "2026-12-21", title: "Lower A"), currentWeek: w51)
                == .savedForLater(w52.savedForLaterMessage))
        #expect(library.paste(plan("2026-W51", day: "2026-12-14", title: "Upper B"), currentWeek: w51) == .showing)

        #expect(try library.plan(for: w51)?.sessions.map(\.title) == ["Upper B"])
        #expect(try library.plan(for: w52)?.sessions.map(\.title) == ["Lower A"])
        #expect(try library.context.fetchCount(FetchDescriptor<StoredPlan>()) == 2)
    }

    @Test func rejectedPasteKeepsTheStoredPlan() throws {
        let library = try inMemoryLibrary()
        #expect(library.paste(plan("2026-W51", day: "2026-12-14", title: "Upper A"), currentWeek: w51) == .showing)
        #expect(
            library.paste(plan("2026-W51", day: "2026-12-14", title: "Upper B", repsMin: 10), currentWeek: w51)
                == .rejected("Plan rejected: repsMin > repsMax in session 2026-W51-1"))
        #expect(try library.plan(for: w51)?.sessions.map(\.title) == ["Upper A"])
    }

    @Test func unreadableStoredPlanIsNotReportedAsMissing() throws {
        let library = try inMemoryLibrary()
        library.context.insert(StoredPlan(isoWeek: "2026-W51", json: Data("{}".utf8), storedAt: .now))
        #expect(try library.plan(for: w52) == nil)
        #expect(throws: DecodingError.self) { try library.plan(for: w51) }
        #expect(library.paste(plan("2026-W51", day: "2026-12-14", title: "Upper A"), currentWeek: w51) == .showing)
        #expect(try library.plan(for: w51)?.sessions.map(\.title) == ["Upper A"])
    }

    private func inMemoryLibrary() throws -> PlanLibrary {
        let store = ModelConfiguration(isStoredInMemoryOnly: true)
        return PlanLibrary(context: ModelContext(try ModelContainer(for: StoredPlan.self, configurations: store)))
    }

    private func plan(_ week: String, day: String, title: String, repsMin: Int = 6) -> String {
        PlanFixtures.plan(week: week, sessions: [(id: "\(week)-1", date: day, title: title)], repsMin: repsMin)
    }
}
