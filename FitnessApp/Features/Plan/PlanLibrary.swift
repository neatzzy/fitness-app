import FitnessCore
import Foundation
import SwiftData

enum PasteOutcome: Equatable {
    case showing
    case savedForLater(String)
    case rejected(String)
}

@MainActor
struct PlanLibrary {
    let context: ModelContext

    func plan(for week: IsoWeek) throws -> Plan? {
        try stored(week).map { try PlanIntake.decode($0.json) }
    }

    func paste(_ text: String, currentWeek: IsoWeek) -> PasteOutcome {
        switch PlanIntake.validate(text, currentWeek: currentWeek) {
        case .failure(let rejection):
            return .rejected(rejection.message)
        case .success(let validated):
            do {
                if let existing = try stored(validated.week) {
                    existing.json = validated.json
                    existing.storedAt = AppEnvironment.now()
                } else {
                    context.insert(
                        StoredPlan(
                            isoWeek: validated.week.description, json: validated.json, storedAt: AppEnvironment.now()))
                }
                try context.save()
            } catch {
                context.rollback()
                return .rejected("Plan not saved: \(error.localizedDescription)")
            }
            return validated.week == currentWeek
                ? .showing : .savedForLater(validated.week.savedForLaterMessage)
        }
    }

    private func stored(_ week: IsoWeek) throws -> StoredPlan? {
        let key = week.description
        return try context.fetch(FetchDescriptor<StoredPlan>(predicate: #Predicate { $0.isoWeek == key })).first
    }
}
