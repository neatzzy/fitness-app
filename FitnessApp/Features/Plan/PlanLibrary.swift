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

    func plan(for week: IsoWeek) -> Plan? {
        let key = week.description
        let descriptor = FetchDescriptor<StoredPlan>(predicate: #Predicate { $0.isoWeek == key })
        guard let stored = try? context.fetch(descriptor).first else { return nil }
        return try? PlanIntake.decode(stored.json)
    }

    func paste(_ text: String, currentWeek: IsoWeek) -> PasteOutcome {
        switch PlanIntake.validate(text, currentWeek: currentWeek) {
        case .failure(let rejection):
            return .rejected(rejection.message)
        case .success(let validated):
            let key = validated.week.description
            let descriptor = FetchDescriptor<StoredPlan>(predicate: #Predicate { $0.isoWeek == key })
            if let existing = try? context.fetch(descriptor).first {
                existing.json = validated.json
                existing.storedAt = AppEnvironment.now()
            } else {
                context.insert(
                    StoredPlan(isoWeek: key, json: validated.json, storedAt: AppEnvironment.now()))
            }
            do {
                try context.save()
            } catch {
                context.rollback()
                return .rejected("Plan not saved: \(error.localizedDescription)")
            }
            return validated.week == currentWeek
                ? .showing : .savedForLater(validated.week.savedForLaterMessage)
        }
    }
}
