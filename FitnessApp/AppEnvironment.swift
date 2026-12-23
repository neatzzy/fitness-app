import Foundation

struct AppEnvironment {
    static func now() -> Date {
        ProcessInfo.processInfo.environment["FITNESS_NOW"]
            .flatMap { ISO8601DateFormatter().date(from: $0) } ?? .now
    }

    static var usesInMemoryStore: Bool {
        ProcessInfo.processInfo.environment["FITNESS_IN_MEMORY_STORE"] == "1"
    }

    static var isUITest: Bool {
        ProcessInfo.processInfo.environment["FITNESS_UI_TEST"] == "1"
    }
}
