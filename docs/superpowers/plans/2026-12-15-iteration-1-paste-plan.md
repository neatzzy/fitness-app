# Iteration 1: Paste a Plan and See the Week — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The athlete pastes plan JSON into the app; a valid plan is stored and the current week's sessions and planned sets are shown; an invalid one is rejected with a precise message and the stored plan is kept.

**Architecture:** `FitnessCore` (Foundation only) owns the plan types, input extraction, decoding, validation, rejection messages and display strings, all unit-tested. The app target stores each valid plan's JSON in one SwiftData record per ISO week, decodes it for display, and drives two SwiftUI screens (week, session) with a `PasteButton`. Acceptance scenarios run as XCUITests through the real paste → validate → store → display path.

**Tech Stack:** Swift 6, SwiftUI, SwiftData, Swift Testing (core), XCTest/XCUITest (UI), XcodeGen.

**Spec:** `docs/superpowers/specs/2026-12-15-iteration-1-paste-plan-design.md` (read it; its "Decided" section and scenarios are binding). Contract: `docs/04-formulation.md` §4.4.

## Global Constraints

- Bundle ID `io.github.neatzzy.FitnessApp` — never changes (OQ5).
- iOS deployment target `18.0`; `SWIFT_VERSION = 6`; strict concurrency complete.
- `FitnessCore` imports only Foundation. No third-party runtime dependencies.
- `FitnessApp.xcodeproj/` and `Local.xcconfig` are git-ignored; regenerate with `xcodegen generate` after adding files.
- Week = ISO 8601 week, Monday–Sunday, athlete's **local** time zone. Plan `date` strings (`YYYY-MM-DD`) are calendar days, not instants.
- Plan schema v1 is unchanged; unknown JSON keys are ignored.
- All athlete-facing copy is English and exactly as written in this plan/spec; dates and numbers formatted with `Locale(identifier: "en_US_POSIX")` so copy is deterministic.
- Rejection copy always starts `Plan rejected: `. Only the first failure is reported.
- Local commands: prefix with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`. Simulator for local runs: `iPhone 18 Pro`.
- Conventional Commits; all work on branch `feat/iteration-1-paste-plan`, one PR to `main` closing #2.
- No code comments explaining what code does; no force-unwraps in production code; no lint suppressions.
- UX/UI follows Apple Human Interface Guidelines: system components (`List`, `NavigationStack`, `PasteButton`, `ContentUnavailableView`, `.alert`), system text styles only (Dynamic Type), semantic colors, SF Symbols; every informative row has a VoiceOver label that reads naturally (no "×" or "–" read aloud).

## Review Focus

1. Whole chat message copied (prose + fenced block, possibly a second fence later) → JSON taken from the **first** fenced block. → Task 1 test `extractsFirstFencedBlock`.
2. Empty or whitespace-only clipboard → `Plan rejected: not plan JSON`, no crash, stored plan untouched. → Task 1 test `rejectsNonJson`.
3. Year boundary: a `2026-W53` plan with a session dated `2027-01-03` is valid; `2027-01-04` is outside. → Task 1 test `dateInsideWeek53`.
4. Late Sunday in a negative-offset time zone: "today" marking uses the local calendar day, so at 2026-12-20 23:30 São Paulo the session dated `2026-12-20` is today and `2026-12-21` is not. → Task 2 test `todayUsesLocalDay`.
5. Decimal edges: `targetRpe` 8.5 and `loadKg` 82.5 accepted and shown as `8.5`/`82.5`; `targetRpe` 10.5 and `restSeconds` 901 rejected; `repsMin` 6.5 rejected as invalid field. → Task 1 tests `acceptsDecimals`, `ruleViolations`, Task 2 test `formatsDecimals`.

---

### Task 1: Core plan intake (types, extraction, decoding, validation) + IsoWeek carryover

**Files:**
- Modify: `FitnessCore/Sources/FitnessCore/Calendar/IsoWeek.swift`
- Modify: `FitnessCore/Tests/FitnessCoreTests/IsoWeekTests.swift`
- Create: `FitnessCore/Sources/FitnessCore/Plan/Plan.swift`
- Create: `FitnessCore/Sources/FitnessCore/Plan/PlanIntake.swift`
- Test: `FitnessCore/Tests/FitnessCoreTests/PlanIntakeTests.swift`

**Interfaces:**
- Produces:
  - `IsoWeek: Comparable` (by year, then week); `IsoWeek("0000-W01") == nil` (year must be ≥ 1).
  - `IsoWeek.contains(day: String) -> Bool?` — `nil` if `day` is not a valid `YYYY-MM-DD` calendar date; otherwise whether that day falls in the week.
  - `public struct Plan: Codable, Sendable, Equatable { schemaVersion: Int; kind: String; isoWeek: String; generatedAt: String?; coachNotes: String?; sessions: [PlannedSession] }`
  - `public struct PlannedSession: Codable, Sendable, Equatable, Identifiable { id: String; date: String; title: String; exercises: [PlannedExercise] }`
  - `public struct PlannedExercise: Codable, Sendable, Equatable { exerciseId: String; name: String; notes: String?; sets: [PlannedSet] }`
  - `public struct PlannedSet: Codable, Sendable, Equatable { repsMin: Int; repsMax: Int; loadKg: Double?; targetRpe: Double?; restSeconds: Int }`
  - All four plan types have explicit `public` memberwise initializers (tests use `import FitnessCore`, not `@testable`).
  - `public struct ValidatedPlan: Sendable, Equatable { plan: Plan; week: IsoWeek; json: Data }` — `json` is the extracted JSON bytes (what gets stored).
  - `public struct PlanRejection: Error, Sendable, Equatable { message: String }`
  - `public enum PlanIntake { static func validate(_ pasted: String, currentWeek: IsoWeek) -> Result<ValidatedPlan, PlanRejection>; static func decode(_ json: Data) throws -> Plan }` — `decode` is for reading back already-stored JSON.

- [ ] **Step 1: Update IsoWeek tests (failing)**

In `IsoWeekTests.swift`: replace force-unwrapping helpers with `try #require(...)` (tests become `throws`); add `"0000-W01"` to `rejectsMalformed` arguments; add:

```swift
@Test func ordersChronologically() throws {
    let a = try #require(IsoWeek("2026-W52")), b = try #require(IsoWeek("2027-W01"))
    #expect(a < b && !(b < a))
}

@Test func containsCalendarDay() throws {
    let w53 = try #require(IsoWeek("2026-W53"))
    #expect(w53.contains(day: "2026-12-28") == true)
    #expect(w53.contains(day: "2027-01-03") == true)
    #expect(w53.contains(day: "2027-01-04") == false)
    #expect(w53.contains(day: "2026-13-01") == nil)
    #expect(w53.contains(day: "2026-02-30") == nil)
    #expect(w53.contains(day: "26-12-28") == nil)
}
```

- [ ] **Step 2: Write `PlanIntakeTests.swift` (failing)**

Fixture: `let validJSON` = the §4.4 plan example verbatim (isoWeek `2026-W52`, session `2026-W52-1` dated `2026-12-21`, one bench-press set `6–8 @ 80 kg, RPE 8, rest 150`). `let w52 = IsoWeek("2026-W52")` via `#require`. Mutations via `replacingOccurrences(of:with:)` on `validJSON`. Helper `func message(_ text: String, week: IsoWeek) -> String?` returns the rejection message or `nil` on success.

```swift
@Test func acceptsSpecExample() throws  // .success; plan.sessions[0].exercises[0].sets[0] == PlannedSet(repsMin: 6, repsMax: 8, loadKg: 80, targetRpe: 8, restSeconds: 150); week == w52; try PlanIntake.decode(result.json) == result.plan
@Test func acceptsFutureWeek() throws    // validJSON with currentWeek 2026-W51 → .success
@Test func ignoresUnknownKeys() throws   // insert "\"extra\": true," after "{" → .success
@Test func extractsFirstFencedBlock() throws
    // "Here is your plan:\n```json\n\(validJSON)\n```\nAnd an example:\n```json\n{}\n```" → .success
    // stored json decodes to the same Plan as validJSON
@Test func acceptsBareJsonWithWhitespace() throws // "\n  \(validJSON)  \n" → .success
@Test(arguments: ["", "   \n", "hello", "[1,2]", "```\nnot json\n```"]) func rejectsNonJson(_ s: String)
    // message == "Plan rejected: not plan JSON"
@Test func namesMissingOrInvalidField()
    // remove "\"repsMin\": 6, " → "Plan rejected: missing or invalid sessions[0].exercises[0].sets[0].repsMin"
    // "\"repsMin\": 6" → "\"repsMin\": 6.5" → same message
    // "\"title\": \"Upper A\"" → "\"title\": 3" → "Plan rejected: missing or invalid sessions[0].title"
@Test func acceptsDecimals() // loadKg 82.5, targetRpe 8.5 → .success with those values
@Test func dateInsideWeek53() // isoWeek 2026-W53, id 2026-W53-1, date 2027-01-03, currentWeek 2026-W53 → .success;
                              // date 2027-01-04 → "Plan rejected: date 2027-01-04 is outside 2026-W53 in session 2026-W53-1"
```

`ruleViolations` — parameterized `(mutation of validJSON, currentWeek, expected message)`; each row one rule, all with currentWeek `2026-W52` unless noted:

| Mutation | Expected message |
|---|---|
| `"schemaVersion": 1` → `2` | `Plan rejected: unsupported schemaVersion 2` |
| `"kind": "plan"` → `"report"` | `Plan rejected: kind is not "plan"` |
| `"isoWeek": "2026-W52"` → `"2026-W5"` | `Plan rejected: invalid isoWeek 2026-W5` |
| none, currentWeek `2027-W01` | `Plan rejected: 2026-W52 is a past week` |
| sessions array → `[]` | `Plan rejected: no sessions` |
| second session identical to the first appended | `Plan rejected: duplicate session id 2026-W52-1` |
| `"date": "2026-12-21"` → `"2026-12-32"` | `Plan rejected: invalid date 2026-12-32 in session 2026-W52-1` |
| `"date": "2026-12-21"` → `"2026-12-28"` | `Plan rejected: date 2026-12-28 is outside 2026-W52 in session 2026-W52-1` |
| exercises array → `[]` | `Plan rejected: no exercises in session 2026-W52-1` |
| `"barbell-bench-press"` → `"Bench_Press"` | `Plan rejected: invalid exerciseId Bench_Press in session 2026-W52-1` |
| sets array → `[]` | `Plan rejected: no sets for barbell-bench-press in session 2026-W52-1` |
| `"repsMin": 6` → `0` | `Plan rejected: repsMin < 1 in session 2026-W52-1` |
| `"repsMin": 6` → `10` | `Plan rejected: repsMin > repsMax in session 2026-W52-1` |
| `"loadKg": 80` → `-5` | `Plan rejected: loadKg < 0 in session 2026-W52-1` |
| `"targetRpe": 8` → `10.5` | `Plan rejected: targetRpe outside 1–10 in session 2026-W52-1` |
| `"restSeconds": 150` → `901` | `Plan rejected: restSeconds outside 0–900 in session 2026-W52-1` |

Plus `firstFailureWins`: both `repsMin` 10 and `restSeconds` 901 → the `repsMin > repsMax` message (document order: within a set, fields checked in the order repsMin, repsMax, loadKg, targetRpe, restSeconds). Plus `nullLoadAndRpeAccepted`: `"loadKg": 80` → `null`, `"targetRpe": 8` → `null` → `.success`.

- [ ] **Step 3: Run tests to verify they fail**

Run: `cd FitnessCore && DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`
Expected: build fails (`Plan`, `PlanIntake`, `contains(day:)` undefined).

- [ ] **Step 4: Implement**

- `IsoWeek`: `Comparable`; guard `year >= 1` in `init?(_:)`; `contains(day:)` parses `YYYY-MM-DD` with a GMT ISO-8601 calendar, rejects non-round-tripping dates (e.g. Feb 30), then compares `IsoWeek(containing:timeZone: .gmt)` to `self`.
- `PlanIntake.validate`: (1) extraction — if the text contains a ```` ``` ```` fence, take the content of the first fenced block (optional language tag on the opening line); else the trimmed text; (2) `JSONDecoder` into `Plan`; a `DecodingError` whose coding path is non-empty → `missing or invalid <path>` with array indices rendered `[n]` and keys joined by `.`; any other decode failure (including empty path) → `not plan JSON`; (3) rules in the table's order (top-level, then sessions in order, depth first). Exercise ID regex `^[a-z0-9]+(-[a-z0-9]+)*$`.

- [ ] **Step 5: Run tests to verify they pass**

Run: same as Step 3. Expected: all tests pass, 0 failures.

- [ ] **Step 6: Lint and commit**

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift format lint --strict --recursive FitnessCore
git add FitnessCore
git commit -m "feat(core): validate pasted plan JSON against schema v1"
```

---

### Task 2: Core display strings

**Files:**
- Create: `FitnessCore/Sources/FitnessCore/Plan/PlanDisplay.swift`
- Test: `FitnessCore/Tests/FitnessCoreTests/PlanDisplayTests.swift`

**Interfaces:**
- Consumes: `PlannedSet`, `PlannedSession`, `IsoWeek` (Task 1).
- Produces:
  - `PlannedSet.summary: String` — visual row text.
  - `PlannedSet.spokenSummary: String` — VoiceOver label.
  - `PlannedSession.dayLabel: String?` — `"Mon 14 Dec"` (`nil` if date invalid).
  - `PlannedSession.isScheduled(on now: Date, timeZone: TimeZone = .current) -> Bool`
  - `IsoWeek.savedForLaterMessage: String` — `"Saved plan for 2026-W52. It shows from Monday 21 Dec."`

- [ ] **Step 1: Write failing tests**

```swift
@Test func formatsSpecSet() {
    let set = PlannedSet(repsMin: 6, repsMax: 8, loadKg: 80, targetRpe: 8, restSeconds: 150)
    #expect(set.summary == "80 kg × 6–8 reps @ RPE 8 · rest 2:30")
    #expect(set.spokenSummary == "80 kilograms, 6 to 8 reps, RPE 8, rest 2 minutes 30 seconds")
}
@Test func formatsBodyweightWithoutRpe() {
    let set = PlannedSet(repsMin: 8, repsMax: 12, loadKg: nil, targetRpe: nil, restSeconds: 90)
    #expect(set.summary == "Bodyweight × 8–12 reps · rest 1:30")
    #expect(set.spokenSummary == "Bodyweight, 8 to 12 reps, rest 1 minute 30 seconds")
}
@Test func formatsFixedRepsAndShortRest() {
    let set = PlannedSet(repsMin: 5, repsMax: 5, loadKg: 100, targetRpe: nil, restSeconds: 45)
    #expect(set.summary == "100 kg × 5 reps · rest 0:45")
    #expect(set.spokenSummary == "100 kilograms, 5 reps, rest 45 seconds")
}
@Test func formatsDecimals() {
    let set = PlannedSet(repsMin: 3, repsMax: 3, loadKg: 82.5, targetRpe: 8.5, restSeconds: 120)
    #expect(set.summary == "82.5 kg × 3 reps @ RPE 8.5 · rest 2:00")
    #expect(set.spokenSummary == "82.5 kilograms, 3 reps, RPE 8.5, rest 2 minutes")
}
@Test func dayLabel()  // date "2026-12-14" → "Mon 14 Dec"; "2026-13-01" → nil
@Test func todayUsesLocalDay() throws {
    let sp = try #require(TimeZone(identifier: "America/Sao_Paulo"))
    let now = try #require(ISO8601DateFormatter().date(from: "2026-12-20T23:30:00-03:00"))
    // session dated "2026-12-20" → true; "2026-12-21" → false (timeZone: sp)
}
@Test func savedForLater() throws {
    #expect(try #require(IsoWeek("2026-W52")).savedForLaterMessage == "Saved plan for 2026-W52. It shows from Monday 21 Dec.")
    #expect(try #require(IsoWeek("2026-W53")).savedForLaterMessage == "Saved plan for 2026-W53. It shows from Monday 28 Dec.")
}
```

Use `PlannedSession(id:date:title:exercises:)` with `exercises: []` for date tests.

- [ ] **Step 2: Run to verify failure** — `cd FitnessCore && DEVELOPER_DIR=… swift test`; expected build failure (members undefined).

- [ ] **Step 3: Implement** in `PlanDisplay.swift`. Numbers: whole values without decimals, else shortest decimal (`82.5`), en_US_POSIX. Rest: `m:ss`; spoken minutes/seconds singular/plural, zero parts omitted (`0` → `"rest 0 seconds"`). Dates: GMT ISO-8601 calendar for parsing `YYYY-MM-DD`, `DateFormatter` en_US_POSIX `"EEE d MMM"` / `"EEEE d MMM"` in GMT. `isScheduled` compares `date` to the `yyyy-MM-dd` string of `now` in `timeZone`.

- [ ] **Step 4: Run to verify pass** — all core tests pass.

- [ ] **Step 5: Lint and commit** — `git commit -m "feat(core): plan display strings"`

---

### Task 3: App — store, week and session screens, paste, acceptance UI tests

**Files:**
- Create: `FitnessApp/Persistence/StoredPlan.swift`
- Create: `FitnessApp/Features/Plan/PlanLibrary.swift`
- Create: `FitnessApp/Features/Plan/SessionScreen.swift`
- Create: `FitnessApp/AppEnvironment.swift`
- Modify: `FitnessApp/FitnessApp.swift`, `FitnessApp/Features/Plan/PlanScreen.swift`
- Modify: `FitnessAppUITests/LaunchTests.swift`
- Create: `FitnessAppUITests/PastePlanTests.swift`, `FitnessAppUITests/PlanFixtures.swift`

**Interfaces:**
- Consumes: Task 1 (`PlanIntake.validate`, `PlanIntake.decode`, `ValidatedPlan`, `IsoWeek`), Task 2 display members.
- Produces (app-internal):
  - `@Model final class StoredPlan { @Attribute(.unique) var isoWeek: String; var json: Data; var storedAt: Date }`
  - `enum PasteOutcome: Equatable { case showing; case savedForLater(String); case rejected(String) }`
  - `@MainActor struct PlanLibrary { init(context: ModelContext); func plan(for week: IsoWeek) -> Plan?; func paste(_ text: String, currentWeek: IsoWeek) -> PasteOutcome }` — on success upserts by `isoWeek` and calls `context.save()` before returning; on rejection writes nothing.
  - `struct AppEnvironment { static func now() -> Date; static var usesInMemoryStore: Bool }` — reads `FITNESS_NOW` (ISO-8601 instant) and `FITNESS_IN_MEMORY_STORE=1` from `ProcessInfo.processInfo.environment`; absent ⇒ real clock / on-disk store.

- [ ] **Step 1: Write failing UI tests**

`PlanFixtures.swift`: `static func plan(week: String, sessions: [(id: String, date: String, title: String)], repsMin: Int = 6) -> String` producing schema-v1 JSON (one bench-press set per session, `repsMax 8, loadKg 80, targetRpe 8, restSeconds 150`, `exerciseId barbell-bench-press`, `notes "Pause 1 s on chest"`).

`PastePlanTests` — each test launches `XCUIApplication` with `launchEnvironment = ["FITNESS_IN_MEMORY_STORE": "1", "FITNESS_NOW": <instant at 12:00 local on the scenario day>]`, puts text on `UIPasteboard.general.string`, and taps the toolbar Paste button (`app.buttons["Paste"]`). One test per approved scenario, names mirroring them:

- `testValidPlanForThisWeekIsPasted` — now 2026-12-15; paste W51 with `2026-W51-1 / 2026-12-14 / Upper A`; expect nav bar `Week 2026-W51`, text `Upper A`, text `Mon 14 Dec`.
- `testMalformedPastedPlanIsRejected` — now 2026-12-15; paste valid W51 (Upper A), then W51 with `repsMin: 10`; expect alert containing `Plan rejected: repsMin > repsMax in session 2026-W51-1`; dismiss; `Upper A` still exists.
- `testPastedTextIsNotAPlan` — paste `hello`; alert text `Plan rejected: not plan JSON`.
- `testNextWeeksPlanPastedOnSunday` — now 2026-12-20; paste valid W51 (Upper A), then valid W52; expect alert `Saved plan for 2026-W52. It shows from Monday 21 Dec.`; dismiss; nav bar `Week 2026-W51`, `Upper A` exists.
- `testSessionShowsPlannedSets` — now 2026-12-21; paste the §4.4 example (W52); tap `Upper A`; expect `Barbell Bench Press`, `Pause 1 s on chest`, and an element whose label is `80 kilograms, 6 to 8 reps, RPE 8, rest 2 minutes 30 seconds` (visible text is `80 kg × 6–8 reps @ RPE 8 · rest 2:30`; assert both via `label` and `value`/static text as SwiftUI exposes them).

(The "Bodyweight set without RPE" scenario is covered by Task 2 `formatsBodyweightWithoutRpe`.)

`LaunchTests`: launch with `FITNESS_IN_MEMORY_STORE=1`; compute the expected title **after** `"No plan yet"` appears, keeping the before/after `IN` match.

- [ ] **Step 2: Run to verify failure**

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodegen generate
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project FitnessApp.xcodeproj -scheme FitnessApp -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```
Expected: new UI tests fail (no Paste button).

- [ ] **Step 3: Implement**

- `FitnessApp`: `.modelContainer(for: StoredPlan.self, inMemory: AppEnvironment.usesInMemoryStore)`.
- `PlanScreen`: `@State currentWeek`, recomputed from `AppEnvironment.now()` on appear and when `scenePhase` becomes `.active` (iteration 0 carryover). Toolbar `PasteButton(payloadType: String.self)` → `PlanLibrary.paste` on the main actor; `.rejected`/`.savedForLater` show `.alert` with the message as title and an OK button; `.showing` refreshes. With a plan: `List` — coach notes section (if present), then sessions sorted by `date` (stable, plan order within a day) as `NavigationLink` rows showing title, `dayLabel`, `"\(n) exercises"` (`"1 exercise"`); sessions where `isScheduled(on: now)` show a "Today" badge and have accessibility label prefix `Today, `. Without: existing `ContentUnavailableView` (keep its copy).
- `SessionScreen(session:)`: `List`, one `Section` per exercise (header = name, `notes` as secondary text), rows `Text(set.summary)` with `.accessibilityLabel(set.spokenSummary)`; navigation title = session title.
- A stored record that fails `PlanIntake.decode` is treated as no plan (cannot happen via paste; guards schema drift).

- [ ] **Step 4: Run to verify pass** — same xcodebuild command; expected `** TEST SUCCEEDED **`, all core and UI tests pass.

- [ ] **Step 5: Manual HIG/Q4 check in simulator** — run the app, paste `docs/planner/sample-plan.json` content (Task 4) or a fixture, then check at the largest accessibility text size (Settings ▸ Accessibility ▸ Display & Text Size) that rows wrap rather than truncate, and in dark mode. Record observations in the task report.

- [ ] **Step 6: Lint and commit** — `swift format lint --strict --recursive FitnessApp FitnessAppUITests`; `git commit -m "feat: paste a plan and see the week's sessions"`

---

### Task 4: Planner instructions and sample plan

**Files:**
- Create: `docs/planner/plan-json-instructions.md`
- Create: `docs/planner/sample-plan.json`
- Test: `FitnessCore/Tests/FitnessCoreTests/SamplePlanTests.swift`

**Interfaces:**
- Consumes: `PlanIntake.validate` (Task 1).

- [ ] **Step 1: Write failing test** — `samplePlanIsValid`: read `docs/planner/sample-plan.json` via a path built from `#filePath` (repo root = three levels up from the test file's directory), `PlanIntake.validate(text, currentWeek: IsoWeek("2026-W51"))` is `.success`.

- [ ] **Step 2: Run to verify failure** — file missing.

- [ ] **Step 3: Write the files**
  - `sample-plan.json`: valid `2026-W51` plan, three sessions (Mon 2026-12-14 "Upper A", Wed 2026-12-16 "Lower A", Fri 2026-12-18 "Upper B"), 3–5 exercises each with realistic sets, including one bodyweight set (`loadKg: null`) and one `targetRpe: null`.
  - `plan-json-instructions.md`: a paste-ready block for the Claude planner's prompt: after the readable plan, output exactly one ```` ```json ```` block conforming to schema v1, listing every §4.4 validation rule plus the extra rules from the spec (non-empty sessions/exercises/sets), E2 (reuse `exerciseId`s, kebab-case), dates inside the ISO week, `restSeconds` 0–900, `targetRpe` 1–10 or null, `loadKg` ≥ 0 or null; include the §4.4 example. Then a short "How to use" for the athlete: copy the message (or code block) → app → Paste.

- [ ] **Step 4: Run to verify pass** — `swift test` all pass.

- [ ] **Step 5: Commit** — `git commit -m "docs: planner JSON instructions and sample plan"`

---

### Controller wrap-up (not delegated)

- Backlog grooming per spec: edit #2–#7 "no scenario" notes to include Q3/Q4 where they apply; #7 story cites G7; add the approved iteration-1 scenarios to #2.
- File a new `user-story` issue: "Share a plan into the app" (R3 share half, Share Extension + App Group).
- Open PR closing #2 with verification evidence; cross-provider final review.
