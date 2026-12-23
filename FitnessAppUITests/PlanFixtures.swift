enum PlanFixtures {
    static func plan(
        week: String,
        sessions: [(id: String, date: String, title: String)],
        repsMin: Int = 6
    ) -> String {
        let renderedSessions = sessions.map { session in
            """
            {
              "id": "\(session.id)",
              "date": "\(session.date)",
              "title": "\(session.title)",
              "exercises": [
                {
                  "exerciseId": "barbell-bench-press",
                  "name": "Barbell Bench Press",
                  "notes": "Pause 1 s on chest",
                  "sets": [
                    { "repsMin": \(repsMin), "repsMax": 8, "loadKg": 80, "targetRpe": 8, "restSeconds": 150 }
                  ]
                }
              ]
            }
            """
        }
        return """
            {
              "schemaVersion": 1,
              "kind": "plan",
              "isoWeek": "\(week)",
              "sessions": [\(renderedSessions.joined(separator: ","))]
            }
            """
    }
}
