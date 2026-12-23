import Foundation
import SwiftData

@Model
final class StoredPlan {
    @Attribute(.unique) var isoWeek: String
    var json: Data
    var storedAt: Date

    init(isoWeek: String, json: Data, storedAt: Date) {
        self.isoWeek = isoWeek
        self.json = json
        self.storedAt = storedAt
    }
}
