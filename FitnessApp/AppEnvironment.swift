import Foundation

struct AppEnvironment {
    static func now() -> Date {
        ProcessInfo.processInfo.environment["FITNESS_NOW"]
            .flatMap { ISO8601DateFormatter().date(from: $0) } ?? .now
    }

    static var usesInMemoryStore: Bool {
        ProcessInfo.processInfo.environment["FITNESS_IN_MEMORY_STORE"] == "1"
    }

    static var scriptedPastes: [String]? {
        ProcessInfo.processInfo.environment["FITNESS_PASTES"]
            .flatMap { try? JSONDecoder().decode([String].self, from: Data($0.utf8)) }
    }
}
