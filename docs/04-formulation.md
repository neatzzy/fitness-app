# Phase 4 — Formulation: Working Out the Details

> Purpose: turn the features selected in Phase 3 into detailed, testable requirements.
> Techniques: goal-oriented specification (goal model), requirements templates,
> specification by example (Given-When-Then), and formal specification (LTL) for critical properties.
>
> Based on the agreed Phase 3 decisions (D1 = Channel A + B fallback). If D1 changes,
> revise §4.4, R1, R16 and the planner expectations E1–E3.

## 4.1 Goal model

Goals (parallelograms) are AND-refined (●) into machine requirements R (assigned to the app,
blue), expectations E on other actors, and domain assumptions DA (trapezoids). By the
correctness criterion, the children of each ● must together entail the parent:
`Req, Dom ⊢ Goal`.

```mermaid
flowchart BT
  classDef goal fill:#fff,stroke:#333
  classDef req fill:#1f6feb,color:#fff,stroke:#0b3d91
  classDef exp fill:#f3e8ff,stroke:#7c3aed
  classDef dom fill:#fef3c7,stroke:#b45309
  classDef ref fill:#000,stroke:#000

  G0[/"G0 Training keeps progressing"/]:::goal
  G1[/"G1 Plan in hand before first session"/]:::goal
  G2[/"G2 Every performed set recorded accurately"/]:::goal
  G3[/"G3 Planner knows what happened last week"/]:::goal
  G4[/"G4 Next plan adapts to last week"/]:::goal
  G5[/"G5 Logging does not disrupt the workout"/]:::goal
  G6[/"G6 Athlete sees own progress"/]:::goal
  G7[/"G7 Avoid disclosure of training and health data"/]:::goal

  r0(( )):::ref --> G0
  G1 & G2 & G4 & G5 & G6 & G7 --> r0

  r1(( )):::ref --> G1
  E1["E1 Planner commits valid plan by Mon 05:00"]:::exp --> r1
  DA7[\"DA7 Phone online at least once a week"/]:::dom --> r1
  R1["R1–R3 Fetch, validate, store plan"]:::req --> r1
  R4["R4 Show plan by session"]:::req --> r1

  r2(( )):::ref --> G2
  DA3[\"DA3 Athlete logs each set right after it"/]:::dom --> r2
  R5["R5–R6 Log sets, substitutions, extras"]:::req --> r2
  R7["R7–R8 Durable offline persistence"]:::req --> r2

  r3(( )):::ref --> G3
  R12["R12–R15 Check-in + HealthKit report"]:::req --> r3
  R16["R16–R18 Upload report, retry, fallback export"]:::req --> r3
  DA6[\"DA6 Health holds sleep and weight"/]:::dom --> r3
  DA7 --> r3

  r4(( )):::ref --> G4
  G3 --> r4
  E3["E3 Planner reads last report before planning"]:::exp --> r4

  r5(( )):::ref --> G5
  R8b["R8 Works with no network"]:::req --> r5
  R9["R9–R11 Rest timer + notification"]:::req --> r5
  DA5[\"DA5 Gym may lack connectivity"/]:::dom --> r5

  r6(( )):::ref --> G6
  R19["R19–R20 History and PRs"]:::req --> r6
  E2["E2 Planner reuses stable exercise IDs"]:::exp --> r6
  G2 --> r6

  r7(( )):::ref --> G7
  R22["R22–R23 Keychain token, single repo, HTTPS"]:::req --> r7
  DA10[\"DA10 Repo stays private; token only on athlete's device"/]:::dom --> r7
```

### Expectations on the Claude planner (world-side, set via its prompt)

| ID | Expectation |
|----|-------------|
| E1 | Each Monday by 05:00 local time, the planner commits `plans/<isoWeek>.json` valid against plan schema v1 (§4.4). |
| E2 | The planner reuses the `exerciseId` of any movement that appeared in earlier plans, and invents new IDs only for new movements (kebab-case, e.g. `barbell-bench-press`). |
| E3 | Before planning week *w*, the planner reads `reports/<w-1>.json` if present. If it is absent, it writes that fact into the plan's `coachNotes`. |

## 4.2 Machine requirements

Template: *[When/While/If \<condition\>,] the app shall \<response\>.*

### Plan intake
- **R1** When the app is in the foreground or runs a background refresh with network access, the app shall download any `plans/<isoWeek>.json` for the current or next ISO week whose content differs from the stored copy.
- **R2** The app shall store a downloaded plan only if it validates against plan schema v1. Otherwise it shall keep the previously stored plan and show the validation error to the athlete.
- **R3** When the athlete pastes or shares plan JSON into the app, the app shall validate and store it as in R2.
- **R4** The app shall display the current week's planned sessions, each with its exercises and planned sets (reps range, target load, target RPE, rest).

### Logging
- **R5** When the athlete marks a set complete, the app shall record the exercise ID, reps, load, optional RPE, and completion time, pre-filled with the planned values. If the athlete does not change the reps, the app shall record the planned range itself (e.g. 6–8), not a single number.
- **R6** The app shall let the athlete substitute an exercise, skip an exercise, add sets or exercises, and log a session not in the plan.
- **R7** The app shall commit each logged set to on-device storage before showing it as completed.
- **R8** All plan viewing, logging, rest-timer and history functions shall work without network connectivity.

### Rest timer
- **R9** When a set is marked complete, the app shall start a rest countdown of the planned set's `restSeconds`, or 120 s for unplanned sets.
- **R10** When the countdown reaches zero, the app shall issue a local notification with sound, including while the app is backgrounded or the phone is locked.
- **R11** While a countdown runs, the athlete shall be able to add or remove 15 s, or skip it.

### Weekly report
- **R12** From Sunday 18:00 local time, the app shall notify the athlete once to complete the weekly check-in, if it has not been submitted.
- **R13** The check-in shall capture soreness (1–5), energy (1–5), zero or more pain flags (body area, severity 1–3, note), and an optional comment.
- **R14** When the check-in is submitted, the app shall read from HealthKit, for each night of the week, total sleep minutes (asleep stages only, attributed to the date the sleep ends), and all body-mass samples in the week, and build the report (§4.4).
- **R15** If HealthKit read access is denied or returns no samples, the app shall still build the report, with empty health arrays and `healthDataStatus` set to `denied` or `noData`.
- **R16** When a report is built, the app shall commit `reports/<isoWeek>.json` to the repository. On failure it shall retry at each later foreground or background refresh until it succeeds, and shall show the pending state.
- **R17** The app shall let the athlete copy or share the report JSON (fallback channel B).
- **R18** The athlete shall be able to submit or resubmit the report for any closed week. A resubmission overwrites the file and increments `revision`.

### Progress
- **R19** For each `exerciseId`, the app shall maintain the heaviest load, the best estimated 1RM (Epley: `load × (1 + reps/30)`, sets of ≤ 12 reps), and the most reps at any load. It shall mark a set as a PR when it beats one of these. For a set saved as a range, the low end counts as its reps.
- **R20** The app shall list the performed sets for an exercise in reverse chronological order.
- **R21** *Reserved* for trend charts (Release R2, formulated in the next wave).

### Security and privacy
- **R22** The app shall store the GitHub token only in the iOS Keychain and shall never include it in exports, logs or reports.
- **R23** The app shall communicate only with `api.github.com` over HTTPS and only with the one configured repository.

### Quality requirements
- **Q1** Logging a set performed exactly as planned shall take at most 1 tap from the session screen.
- **Q2** After a force-quit or crash, no set that was shown as completed shall be lost (follows from R7).
- **Q3** From cold launch, the current session shall be visible within 2 s on the athlete's iPhone.
- **Q4** All screens shall support Dynamic Type and VoiceOver labels.

## 4.3 Machine inputs and outputs (context diagram, formulation level)

```mermaid
flowchart LR
  classDef machine fill:#1f6feb,color:#fff,stroke:#0b3d91,stroke-width:3px,font-weight:bold
  Athlete(["Athlete"])
  App["Fitness App"]:::machine
  HK["HealthKit"]
  GH["GitHub repo"]
  OS["iOS notifications"]
  Athlete -- "in: sessionStarted, sessionFinished, setCompleted, setEdited, setAdded, exerciseAdded, exerciseSubstituted, exerciseSkipped, timerAdjusted, timerSkipped, checkInSubmitted, reportResubmitted, planPasted, token" --> App
  iOS["iOS app lifecycle"] -- "in: appForegrounded, backgroundRefresh, networkAvailable" --> App
  App -- "out: planView, planRejectedError, prBadge, historyView, uploadPendingState, reportJSON" --> Athlete
  App -- "out: readRequest (sleepAnalysis, bodyMass)" --> HK
  HK -- "in: sleep samples, body-mass samples, authStatus" --> App
  App -- "out: getFile plans/*, putFile reports/*" --> GH
  GH -- "in: plan JSON, HTTP status" --> App
  App -- "out: restOver, checkInReminder" --> OS
```

## 4.4 Interface specification — exchange contract v1

Repository layout:

```
plans/2026-W52.json     # written by planner, read by app
reports/2026-W51.json   # written by app, read by planner
```

### Plan (planner → app)

```json
{
  "schemaVersion": 1,
  "kind": "plan",
  "isoWeek": "2026-W52",
  "generatedAt": "2026-12-21T05:00:00+00:00",
  "coachNotes": "Deload week. Last week's report was received.",
  "sessions": [
    {
      "id": "2026-W52-1",
      "date": "2026-12-21",
      "title": "Upper A",
      "exercises": [
        {
          "exerciseId": "barbell-bench-press",
          "name": "Barbell Bench Press",
          "notes": "Pause 1 s on chest",
          "sets": [
            { "repsMin": 6, "repsMax": 8, "loadKg": 80, "targetRpe": 8, "restSeconds": 150 }
          ]
        }
      ]
    }
  ]
}
```

Validation rules (R2):
- `schemaVersion` must be 1 and `kind` must be `"plan"`.
- `isoWeek` must match `^\d{4}-W\d{2}$` and the file name.
- Each `date` must fall inside `isoWeek`.
- `exerciseId` must match `^[a-z0-9]+(-[a-z0-9]+)*$`.
- Integer `1 ≤ repsMin ≤ repsMax`.
- `loadKg ≥ 0` or `null` (bodyweight).
- `targetRpe` is in 1–10 or `null`.
- `restSeconds` is in 0–900.
- Session IDs must be unique.
- There must be at least one session, one exercise per session and one set per exercise.
- `isoWeek` must not be before the current week.

### Report (app → planner)

```json
{
  "schemaVersion": 1,
  "kind": "report",
  "isoWeek": "2026-W51",
  "planGeneratedAt": "2026-12-14T05:00:00+00:00",
  "revision": 1,
  "submittedAt": "2026-12-20T19:42:00+00:00",
  "sessions": [
    {
      "plannedSessionId": "2026-W51-1",
      "startedAt": "2026-12-14T18:02:00+00:00",
      "endedAt": "2026-12-14T19:10:00+00:00",
      "notes": "",
      "exercises": [
        {
          "exerciseId": "barbell-bench-press",
          "substitutedFor": null,
          "skipped": false,
          "sets": [
            { "repsMin": 6, "repsMax": 8, "loadKg": 80, "rpe": 8.5, "completedAt": "2026-12-14T18:10:00+00:00", "isPr": true }
          ]
        }
      ]
    }
  ],
  "checkIn": {
    "soreness": 2,
    "energy": 4,
    "painFlags": [ { "bodyArea": "left shoulder", "severity": 1, "note": "pinch on overhead press" } ],
    "comment": "Slept badly Wednesday."
  },
  "health": {
    "healthDataStatus": "ok",
    "sleep": [ { "date": "2026-12-14", "asleepMinutes": 412 } ],
    "bodyMass": [ { "date": "2026-12-15", "kg": 82.4 } ]
  }
}
```

- `plannedSessionId` is `null` for off-plan sessions.
- A performed set carries `repsMin` and `repsMax`. They are equal when the athlete entered a count, and hold the planned range when the set was logged as planned (R5).
- `substitutedFor` holds the planned `exerciseId` when the athlete swapped exercises.
- `healthDataStatus` is one of `ok | denied | noData`.

## 4.5 Specification by example (acceptance scenarios)

```gherkin
Feature: Plan intake
  Scenario: Valid new plan is downloaded
    Given the stored plan is for 2026-W51
    And the repository contains a valid plans/2026-W52.json
    When the app comes to the foreground with network access
    Then the week 2026-W52 plan is shown for Monday 2026-12-21

  Scenario: Malformed plan is rejected
    Given the stored plan is for 2026-W52
    And the repository's plans/2026-W52.json has a set with repsMin 10 and repsMax 8
    When the app refreshes plans
    Then the previously stored 2026-W52 plan is still shown
    And the athlete sees "Plan rejected: repsMin > repsMax in session 2026-W52-1"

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

Feature: Offline logging
  Scenario: Set survives a force-quit with no network
    Given the phone is in airplane mode
    And the athlete is in session "Upper A"
    When the athlete completes set 1 of Barbell Bench Press with 8 reps at 80 kg
    And the app is force-quit and relaunched
    Then set 1 of Barbell Bench Press shows 8 reps at 80 kg as completed

Feature: Rest timer
  Scenario: Alert while phone is locked
    Given the planned rest for the set is 150 seconds
    When the athlete completes the set and locks the phone
    Then a "Rest over" notification is delivered 150 seconds after completion

Feature: Weekly report
  Scenario: HealthKit access denied
    Given the athlete denied HealthKit read access
    When the athlete submits the 2026-W51 check-in
    Then reports/2026-W51.json is committed with healthDataStatus "denied" and empty sleep and bodyMass

  Scenario: Upload while offline
    Given the phone has no network
    When the athlete submits the 2026-W51 check-in
    Then the report is shown as "pending upload"
    And when the network returns and the app is next foregrounded, reports/2026-W51.json is committed

Feature: Personal records
  Scenario: New heaviest load
    Given the heaviest logged Barbell Bench Press set is 80 kg
    When the athlete completes a set of 3 reps at 85 kg
    Then the set is marked as a PR
```

## 4.6 Formal specification of critical properties (LTL)

`□` = always, `◇≤t` = within time t, `→` = implies.

| Property | Formula |
|----------|---------|
| R7 / Q2 durability | `□ (ShownCompleted(s) → PersistedLocally(s))` |
| R2 plan validity | `□ (StoredPlan(p) → Valid(p))` |
| R9–R10 rest alert | `□ (SetCompleted(s) → (◇≤rest(s) RestAlert(s)) ∨ TimerSkipped(s))` |
| R16 eventual delivery (under DA7) | `□ (ReportBuilt(w) → ◇ ReportCommitted(w))` |
| E3 / G3 (world) | `□ (PlanCommitted(w+1) → ReportRead(w) ∨ NotesMentionMissingReport(w+1))` |
| R22 token secrecy | `□ ¬ Contains(export ∪ log ∪ report, token)` |
