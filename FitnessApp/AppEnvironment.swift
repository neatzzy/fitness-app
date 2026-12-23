import Foundation
import SwiftData

struct AppEnvironment {
    static func now() -> Date {
        ProcessInfo.processInfo.environment["FITNESS_NOW"]
            .flatMap { ISO8601DateFormatter().date(from: $0) } ?? .now
    }

    static var store: ModelConfiguration {
        let environment = ProcessInfo.processInfo.environment
        if let path = environment["FITNESS_STORE_PATH"] {
            return ModelConfiguration(url: URL(filePath: path))
        }
        return ModelConfiguration(isStoredInMemoryOnly: environment["FITNESS_IN_MEMORY_STORE"] == "1")
    }

    static var scriptedPastes: [String]? {
        ProcessInfo.processInfo.environment["FITNESS_PASTES"]
            .flatMap { try? JSONDecoder().decode([String].self, from: Data($0.utf8)) }
    }
}
