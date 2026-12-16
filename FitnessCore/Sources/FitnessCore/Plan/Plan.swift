public struct Plan: Codable, Sendable, Equatable {
    public let schemaVersion: Int
    public let kind: String
    public let isoWeek: String
    public let generatedAt: String?
    public let coachNotes: String?
    public let sessions: [PlannedSession]

    public init(
        schemaVersion: Int, kind: String, isoWeek: String, generatedAt: String?, coachNotes: String?,
        sessions: [PlannedSession]
    ) {
        self.schemaVersion = schemaVersion
        self.kind = kind
        self.isoWeek = isoWeek
        self.generatedAt = generatedAt
        self.coachNotes = coachNotes
        self.sessions = sessions
    }
}

public struct PlannedSession: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let date: String
    public let title: String
    public let exercises: [PlannedExercise]

    public init(id: String, date: String, title: String, exercises: [PlannedExercise]) {
        self.id = id
        self.date = date
        self.title = title
        self.exercises = exercises
    }
}

public struct PlannedExercise: Codable, Sendable, Equatable {
    public let exerciseId: String
    public let name: String
    public let notes: String?
    public let sets: [PlannedSet]

    public init(exerciseId: String, name: String, notes: String?, sets: [PlannedSet]) {
        self.exerciseId = exerciseId
        self.name = name
        self.notes = notes
        self.sets = sets
    }
}

public struct PlannedSet: Codable, Sendable, Equatable {
    public let repsMin: Int
    public let repsMax: Int
    public let loadKg: Double?
    public let targetRpe: Double?
    public let restSeconds: Int

    public init(repsMin: Int, repsMax: Int, loadKg: Double?, targetRpe: Double?, restSeconds: Int) {
        self.repsMin = repsMin
        self.repsMax = repsMax
        self.loadKg = loadKg
        self.targetRpe = targetRpe
        self.restSeconds = restSeconds
    }

    private enum CodingKeys: String, CodingKey {
        case repsMin, repsMax, loadKg, targetRpe, restSeconds
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        repsMin = try Self.wholeNumber(.repsMin, in: container)
        repsMax = try Self.wholeNumber(.repsMax, in: container)
        loadKg = try container.decodeIfPresent(Double.self, forKey: .loadKg)
        targetRpe = try container.decodeIfPresent(Double.self, forKey: .targetRpe)
        restSeconds = try Self.wholeNumber(.restSeconds, in: container)
    }

    private static func wholeNumber(_ key: CodingKeys, in container: KeyedDecodingContainer<CodingKeys>) throws -> Int {
        let value = try container.decode(Double.self, forKey: key)
        guard let whole = Int(exactly: value) else {
            throw DecodingError.typeMismatch(
                Int.self,
                .init(codingPath: container.codingPath + [key], debugDescription: "Expected a whole number"))
        }
        return whole
    }
}
