# Iteration 1 design: paste a plan and see the week

Status: approved by the athlete 2026-12-23.
Issue: #2. Requirements: R2, R3 (paste only), R4, Q4. Parent design: `2026-12-15-r1-engineering-design.md`.

## Intent

The athlete gets this week's plan onto the iPhone before the first session (G1), without
waiting for GitHub sync (iteration 6). The weekly planner still writes in a claude.ai chat;
it will also emit a plan schema v1 JSON block that the athlete copies and pastes into the app.

## Goals

- Paste plan JSON; a valid plan is stored, an invalid one is rejected with a precise message
  while the previously stored plan stays (R2, R3).
- See the current week as a list of sessions by day; open a session to see each exercise,
  its coach note and its planned sets (R4).
- Dynamic Type and VoiceOver on both screens (Q4); Apple HIG throughout.
- A planner prompt addition so the athlete's Claude chat produces valid JSON, plus a sample
  plan so the app can be tried today.

## Non-goals (this iteration)

- Share-sheet import (R3's "shares"): needs a Share Extension target and an App Group; filed
  as its own story.
- Set types (warm-up, failure, drop), muscle split, exercise illustrations, history, charts.
  Plan schema v1 stays unchanged (athlete's decision).
- Logging, rest timer, sync, offline concerns beyond "stored locally".

## Anti-goals

- A rejected paste must never alter or remove the stored plan.
- No clipboard permission prompt ("Allow paste?") on every paste.

## Approaches considered (storage)

| | Approach | Trade-off |
|-|----------|-----------|
| **A (chosen)** | One SwiftData record per ISO week holding the pasted JSON bytes; decode to `FitnessCore` value types for display | Least code; exact copy kept for R1's "differs from stored copy"; later logging references planned items by session ID and position |
| B | Normalize into SwiftData session/exercise/set entities | ~3× model code, migration per schema change; only pays if planned sets are queried across weeks |
| C | JSON file in Application Support, no database | Contradicts parent design; iteration 2 needs SwiftData anyway |

The athlete chose A and paste-only scope.

## Decided

**Core (`FitnessCore`, Foundation only, Swift Testing):**
- `Plan` value types mirroring §4.4 (`Plan`, `PlannedSession`, `PlannedExercise`, `PlannedSet`),
  `Codable`, `Sendable`. Unknown JSON keys are ignored (forward compatibility).
- `PlanValidator`: decode then apply every §4.4 rule except "isoWeek matches the file name"
  (no file on paste). Result: a valid `Plan` or one athlete-facing error string.
- Error text format: `Plan rejected: <reason>[ in session <id>]`. Examples:
  - `Plan rejected: repsMin > repsMax in session 2026-W52-1` (exact §4.5 text)
  - `Plan rejected: not plan JSON` (text that does not decode)
  - `Plan rejected: date 2026-12-28 is outside 2026-W52 in session 2026-W52-3`
  - `Plan rejected: duplicate session id 2026-W52-1`
  - `Plan rejected: unsupported schemaVersion 2`
- Only the first error is shown (my call: the athlete fixes it by asking the planner to regenerate, not by editing JSON).
- Input extraction (my call): if the pasted text contains a fenced code block, its content is
  the JSON; otherwise the whole text (trimmed) is. A fence counts only at the start of a line. The extracted JSON is what gets stored.
  Covers both the chat's code-block copy button and a whole-message copy.
- Structural decode failures name the field (my call):
  `Plan rejected: missing or invalid sessions[0].exercises[1].sets[0].repsMin`.
- `schemaVersion` and `kind` are checked first, so a newer plan or a report is named as such.
  The other rules run in document order (top-level fields, then sessions in order, depth first); the
  first failure is reported.
- Extra rules beyond §4.4 (my calls, anti-goal: a bad paste must not blank a good week):
  `sessions`, each session's `exercises` and each exercise's `sets` must be non-empty;
  a plan for a week before the current one is rejected (`Plan rejected: 2026-W50 is a past week`).
- `targetRpe` and `loadKg` are decimals (my call: half-point RPE and 82.5 kg are normal);
  shown as `8` or `8.5`.
- A valid paste replaces that week's record even if its `generatedAt` is older (my call:
  pasting is deliberate).

**Persistence (app target, SwiftData):**
- `StoredPlan { isoWeek: String (unique), json: Data, storedAt: Date }`.
- A valid paste for a week replaces that week's record; other weeks are untouched.

**UI (SwiftUI, HIG):**
- Week screen: navigation title `Week 2026-W51`; coach notes at top; one row per session
  (weekday + date, title, exercise count), ordered by date then plan order; every session dated today is visually marked and announced by
  VoiceOver as "Today"; `PasteButton` in the toolbar.
- Session screen: title = session title; one section per exercise (name as header, note
  below), one row per set: `80 kg × 6–8 reps @ RPE 8 · rest 2:30`.
  `loadKg null` → `Bodyweight`; `targetRpe null` → RPE part omitted; `repsMin == repsMax` → `8 reps`.
- Rejection: an alert with the error text; the screen behind is unchanged.
- Pasting a valid plan for a week other than the current one stores it and shows a
  confirmation: `Saved plan for 2026-W52. It shows from Monday 21 Dec.`
- No plan stored for the current week: the existing "No plan yet" view, with the Paste button.
- The week (title and "today") is recomputed when the app becomes active (fixes iteration 0
  carryover: title went stale across midnight Sunday).

**Planner side (world, I7 partial):**
- `docs/planner/plan-json-instructions.md`: text the athlete adds to the Claude planner's
  prompt so it ends each plan with one fenced JSON block valid against schema v1.
- `docs/planner/sample-plan.json`: a valid plan for trying the app. `scripts/sample-plan.sh` moves it
  to the current week, because past weeks are rejected.

## Acceptance scenarios (approved by the athlete 2026-12-23)

```gherkin
Feature: Paste plan
  Scenario: Valid plan for this week is pasted
    Given today is Tuesday 2026-12-15
    And no plan is stored
    When the athlete pastes a valid 2026-W51 plan with session "Upper A" on 2026-12-14
    Then the week 2026-W51 shows "Upper A" on Mon 14 Dec

  Scenario: Malformed pasted plan is rejected
    Given the stored 2026-W51 plan shows "Upper A"
    When the athlete pastes a 2026-W51 plan with a set with repsMin 10 and repsMax 8 in session 2026-W51-1
    Then the athlete sees "Plan rejected: repsMin > repsMax in session 2026-W51-1"
    And "Upper A" is still shown

  Scenario: Pasted text is not a plan
    When the athlete pastes "hello"
    Then the athlete sees "Plan rejected: not plan JSON"

  Scenario: Next week's plan pasted on Sunday
    Given today is Sunday 2026-12-20
    And the stored 2026-W51 plan shows "Upper A"
    When the athlete pastes a valid 2026-W52 plan
    Then the athlete sees "Saved plan for 2026-W52. It shows from Monday 21 Dec."
    And the week 2026-W51 still shows "Upper A"

Feature: Week view
  Scenario: Session shows planned sets
    Given the stored plan is the §4.4 example for 2026-W52
    And today is Monday 2026-12-21
    When the athlete opens "Upper A"
    Then the athlete sees "Barbell Bench Press" with note "Pause 1 s on chest"
    And set 1 reads "80 kg × 6–8 reps @ RPE 8 · rest 2:30"

  Scenario: Bodyweight set without RPE
    Given a planned set with loadKg null, targetRpe null, repsMin 8, repsMax 12, restSeconds 90
    Then the set reads "Bodyweight × 8–12 reps · rest 1:30"
```

The existing §4.5 "Malformed plan is rejected" scenario covers downloads (iteration 6); the
second scenario above is its paste counterpart.

## Carryover from iteration 0 (folded in)

- Week title refresh on becoming active (above); LaunchTests samples the expected week after the screen appears.
- `IsoWeek` rejects year 0000 (my call: no real plan has it).
- Test helpers stop force-unwrapping.
- Backlog grooming of #2–#7 (Q3/Q4 notes; #7 cites G7) done as issue edits, no code.

## Left to the builder

- How UI tests control "today" and the pasteboard (e.g. a launch argument read only in
  UI-test runs); must exercise the real paste → validate → store → display path. XCUITest cannot
  trigger `PasteButton`, so tests script the pasted text and the button is checked on the iPhone.
- SwiftData container setup, view/file naming, number and duration formatting details
  beyond the examples above.
