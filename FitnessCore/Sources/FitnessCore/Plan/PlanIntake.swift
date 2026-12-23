import Foundation

public struct ValidatedPlan: Sendable, Equatable {
    public let plan: Plan
    public let week: IsoWeek
    public let json: Data
}

public struct PlanRejection: Error, Sendable, Equatable {
    public let message: String

    init(_ reason: String) {
        message = "Plan rejected: " + reason
    }
}

public enum PlanIntake {
    public static func validate(_ pasted: String, currentWeek: IsoWeek) -> Result<ValidatedPlan, PlanRejection> {
        let json = Data(extractJSON(from: pasted).utf8)
        do {
            try check(JSONDecoder().decode(Header.self, from: json))
            let plan = try decode(json)
            let week = try check(plan, currentWeek: currentWeek)
            return .success(ValidatedPlan(plan: plan, week: week, json: json))
        } catch let rejection as PlanRejection {
            return .failure(rejection)
        } catch let error as DecodingError {
            return .failure(rejection(for: error))
        } catch {
            return .failure(PlanRejection("not plan JSON"))
        }
    }

    public static func decode(_ json: Data) throws -> Plan {
        try JSONDecoder().decode(Plan.self, from: json)
    }

    private static func extractJSON(from text: String) -> String {
        let fence = /^[ \t]*```.*$/.anchorsMatchLineEndings()
        guard let open = text.firstMatch(of: fence) else {
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let body = text[open.range.upperBound...]
        let content = body.firstMatch(of: fence).map { body[..<$0.range.lowerBound] } ?? body
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func rejection(for error: DecodingError) -> PlanRejection {
        let path: [CodingKey]
        switch error {
        case .typeMismatch(_, let context), .valueNotFound(_, let context), .dataCorrupted(let context):
            path = context.codingPath
        case .keyNotFound(let key, let context):
            path = context.codingPath + [key]
        @unknown default:
            path = []
        }
        guard !path.isEmpty else { return PlanRejection("not plan JSON") }
        let rendered = path.reduce(into: "") { result, key in
            if let index = key.intValue {
                result += "[\(index)]"
            } else {
                result += (result.isEmpty ? "" : ".") + key.stringValue
            }
        }
        return PlanRejection("missing or invalid \(rendered)")
    }

    private struct Header: Decodable {
        let schemaVersion: Int
        let kind: String

        private enum CodingKeys: String, CodingKey {
            case schemaVersion, kind
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            schemaVersion = try container.decodeWholeNumber(forKey: .schemaVersion)
            kind = try container.decode(String.self, forKey: .kind)
        }
    }

    private static func check(_ header: Header) throws {
        guard header.schemaVersion == 1 else {
            throw PlanRejection("unsupported schemaVersion \(header.schemaVersion)")
        }
        guard header.kind == "plan" else { throw PlanRejection("kind is not \"plan\"") }
    }

    private static func check(_ plan: Plan, currentWeek: IsoWeek) throws -> IsoWeek {
        guard let week = IsoWeek(plan.isoWeek) else { throw PlanRejection("invalid isoWeek \(plan.isoWeek)") }
        guard week >= currentWeek else { throw PlanRejection("\(week) is a past week") }
        guard !plan.sessions.isEmpty else { throw PlanRejection("no sessions") }
        var seenIds = Set<String>()
        for session in plan.sessions {
            guard seenIds.insert(session.id).inserted else {
                throw PlanRejection("duplicate session id \(session.id)")
            }
            try check(session, in: week)
        }
        return week
    }

    private static func check(_ session: PlannedSession, in week: IsoWeek) throws {
        let location = "in session \(session.id)"
        switch week.contains(day: session.date) {
        case nil: throw PlanRejection("invalid date \(session.date) \(location)")
        case false?: throw PlanRejection("date \(session.date) is outside \(week) \(location)")
        case true?: break
        }
        guard !session.exercises.isEmpty else { throw PlanRejection("no exercises \(location)") }
        for exercise in session.exercises {
            guard exercise.exerciseId.wholeMatch(of: /[a-z0-9]+(-[a-z0-9]+)*/) != nil else {
                throw PlanRejection("invalid exerciseId \(exercise.exerciseId) \(location)")
            }
            guard !exercise.sets.isEmpty else {
                throw PlanRejection("no sets for \(exercise.exerciseId) \(location)")
            }
            for set in exercise.sets {
                try check(set, location: location)
            }
        }
    }

    private static func check(_ set: PlannedSet, location: String) throws {
        guard set.repsMin >= 1 else { throw PlanRejection("repsMin < 1 \(location)") }
        guard set.repsMin <= set.repsMax else { throw PlanRejection("repsMin > repsMax \(location)") }
        if let load = set.loadKg, load < 0 { throw PlanRejection("loadKg < 0 \(location)") }
        if let rpe = set.targetRpe, !(1...10).contains(rpe) {
            throw PlanRejection("targetRpe outside 1–10 \(location)")
        }
        guard (0...900).contains(set.restSeconds) else { throw PlanRejection("restSeconds outside 0–900 \(location)") }
    }
}
