# Phase 2 — Exploration: Understanding Problems and Exploring Solutions

> Purpose: understand the world-as-is (perspectives, terminology, processes, problems) and
> generate *ideas* (not yet requirements) for the world-to-be.

## 2.1 Elicitation record

| Technique | Source | Date |
|-----------|--------|------|
| Structured interview (questionnaire) | Athlete / product owner | 2026-12-15 |
| Background research | Hevy feature set (reference product), Apple HealthKit, Claude scheduled activities | 2026-12-15 |
| Modelling | Domain scenarios, context diagrams, conceptual model (this document) | 2026-12-15 |

Interview answers:

| Question | Answer |
|----------|--------|
| How does the weekly plan arrive today? | A scheduled Claude activity posts it as a **claude.ai chat message**. |
| What should go back to Claude each week? | **Workout logs**, **subjective notes** (soreness, energy, pain, comments), **sleep and body weight** from Apple Health. Heart-rate/HRV vitals were *not* selected. |
| Preferred channel between app and Claude? | **Private GitHub repository** (JSON files as a shared mailbox). |
| Must-haves beyond logging the plan? | **Fully offline in the gym**, **progress charts / PRs**, **rest timer + notifications**. Apple Watch app was *not* selected. |

## 2.2 World-as-is

### Domain scenario S1 — current weekly loop (textual)

*Part I: Planning*
1. The Claude scheduled activity generates next week's plan and posts it in a claude.ai chat.
2. The athlete reads the plan in the Claude app.

*Part II: Training*
3. At the gym, the athlete opens the chat to see the day's session.
4. The athlete performs sets and records them somewhere else, or not at all (e.g. memory, notes, a separate logging app).
5. The athlete times rests with a phone clock, or by feel.

*Part III: Feedback*
6. At the end of the week, the athlete must remember and retype what was done, plus sleep, weight and how they felt, into the chat, or the planner proceeds without that information.

### Domain scenario S1 as a sequence diagram

```mermaid
sequenceDiagram
  actor Athlete
  participant Planner as Claude Weekly Planner
  participant Chat as claude.ai chat
  participant Health as Apple Health
  Planner->>Chat: post weekly plan (free text)
  Athlete->>Chat: read today's session
  Note over Athlete: performs sets, logs them elsewhere or not at all
  Athlete->>Health: (indirectly) sleep and weight recorded by Watch/scale
  Athlete-->>Chat: optionally retype summary of week
  Planner->>Chat: next plan (may lack real data)
```

### Problems in the world-as-is

| ID | Problem | Goals hurt |
|----|---------|-----------|
| P1 | The plan is free text in a chat: awkward to follow set by set during a session. | G2, G5 |
| P2 | Performed sets are not recorded in one structured place, so the data is lost or inconsistent. | G2, G6 |
| P3 | Feedback to the planner is manual and incomplete, so plans cannot adapt to what really happened. | G3, G4 |
| P4 | Sleep and weight live in Apple Health but never reach the planner. | G3 |
| P5 | Rest periods are timed by hand. | G5 |
| P6 | There is no history view, so progress (PRs, trends) is invisible. | G6 |

## 2.3 Domain conceptual model

Entities, attributes and associations of the *world* (the athlete's training domain), using
a UML class-diagram subset. This defines vocabulary; it is not a database design.

```mermaid
classDiagram
  class Athlete
  class WeeklyPlan {
    isoWeek
    generatedAt
    coachNotes
  }
  class PlannedSession {
    date
    title
  }
  class Exercise {
    exerciseId
    name
  }
  class PlannedSet {
    repsMin
    repsMax
    targetLoad
    targetRPE
    restSeconds
  }
  class PerformedSession {
    startedAt
    endedAt
    notes
  }
  class PerformedSet {
    reps
    load
    rpe
    completedAt
  }
  class WeeklyReport {
    isoWeek
    sentAt
  }
  class SubjectiveCheckIn {
    soreness
    energy
    comment
  }
  class PainFlag {
    bodyArea
    severity
  }
  class SleepNight {
    date
    asleepMinutes
  }
  class BodyWeightMeasurement {
    date
    kilograms
  }

  Athlete "1" -- "*" WeeklyPlan : follows
  WeeklyPlan "1" *-- "*" PlannedSession
  PlannedSession "1" *-- "*" PlannedSet
  PlannedSet "*" --> "1" Exercise : of
  PerformedSession "*" --> "0..1" PlannedSession : realises
  PerformedSession "1" *-- "*" PerformedSet
  PerformedSet "*" --> "1" Exercise : of
  WeeklyReport "1" --> "1" WeeklyPlan : answers
  WeeklyReport "1" o-- "*" PerformedSession
  WeeklyReport "1" o-- "0..1" SubjectiveCheckIn
  SubjectiveCheckIn "1" *-- "*" PainFlag
  WeeklyReport "1" o-- "*" SleepNight
  WeeklyReport "1" o-- "*" BodyWeightMeasurement
```

Notes:
- `PerformedSession → PlannedSession` is `0..1`: the athlete may train off-plan.
- `PerformedSet → Exercise` may differ from the planned exercise (substitution).
- `Exercise.exerciseId` must be stable across weeks; PRs and trends depend on it (see DA4).

## 2.4 Domain assumptions identified so far

| ID | Assumption | Kind | Confidence |
|----|-----------|------|-----------|
| DA1 | The planner produces each week's plan in an agreed machine-readable format. | Expectation on Claude | Medium: needs prompt change |
| DA2 | The planner reads the latest report before generating the next plan. | Expectation on Claude | Medium |
| DA3 | The athlete carries the iPhone during sessions and enters each set shortly after performing it. | Expectation on athlete | High |
| DA4 | The planner uses the same `exerciseId` for the same movement every week. | Expectation on Claude | Medium: must be in the prompt |
| DA5 | The gym may have no connectivity. | Fact | High |
| DA6 | Apple Health contains sleep and body-weight samples for most days (from Watch, scale, or manual entry). | Fact about athlete's setup | To verify |
| DA7 | The iPhone is online at least once between the end of the week and the planner's next run. | Expectation | High |
| DA8 | A claude.ai chat scheduled activity cannot read or commit files in a GitHub repository by itself. | Platform fact | **To verify**. It drives the Phase 3 decision. |
| DA9 | Week = ISO week, Monday–Sunday, athlete's local time zone. | Convention | To confirm with athlete |
| DA10 | The exchange repository stays private, and its access token exists only on the athlete's devices and in the planner's configuration. | Expectation on athlete | High |

## 2.5 Ideas for the world-to-be

Ideas change the machine, the world, or both. Not all will be selected (Phase 3).

| ID | Idea | Changes | Addresses |
|----|------|---------|-----------|
| I1 | iPhone app that shows the week's plan session by session and logs each set against it. | Machine | P1, P2 |
| I2 | Fully local storage; the app never needs connectivity during a session. | Machine | G5, DA5 |
| I3 | Automatic rest timer after each logged set, with a local notification when rest ends. | Machine | P5 |
| I4 | History, PR detection, and per-exercise trend charts. | Machine | P6 |
| I5 | End-of-week report generated automatically (logs + subjective check-in + sleep + weight). | Machine | P3, P4 |
| I6a | **Channel A:** move the weekly planner to a Claude Code *routine* (scheduled cloud agent) that commits `plans/<week>.json` to a private GitHub repo and reads `reports/<week>.json`; the app syncs with that repo. | World + machine | P3, DA1, DA2 |
| I6b | **Channel B:** keep the claude.ai chat; the planner emits a JSON block; the athlete pastes or shares it into the app; the app exports the report for the athlete to paste back. | Machine (+ prompt) | P3 with manual steps |
| I6c | **Channel C:** own backend + MCP server that Claude can call. | World + machine | P3 |
| I7 | Change the planner prompt to emit a versioned JSON schema with stable exercise IDs. | World (prompt) | DA1, DA4 |
| I8 | Subjective check-in prompt at the end of the week (soreness, energy, pain flags, comment). | Machine | G3 |
| I9 | Write completed workouts to Apple Health as workouts. | Machine | Not requested |
| I10 | Apple Watch companion app. | Machine | Not requested (deferred) |

## 2.6 World-to-be context diagram (with Channel A)

```mermaid
flowchart LR
  classDef machine fill:#1f6feb,color:#fff,stroke:#0b3d91,stroke-width:3px,font-weight:bold
  Athlete(["Athlete (person)"])
  App["Fitness App (iPhone)"]:::machine
  Health["Apple Health (HealthKit)"]
  Notif["iOS Notifications"]
  Repo["Private GitHub repo: plans/, reports/"]
  Routine["Claude Weekly Planner (Claude Code routine)"]

  Athlete <-- "Training Log UI" --> App
  App -- "rest-over alert" --> Notif --> Athlete
  App -- "sleep and body-weight query" --> Health
  App <-- "plan download / report upload" --> Repo
  Routine <-- "commit plan / read report" --> Repo
```

## 2.7 Domain scenario S2 — weekly loop, world-to-be

```mermaid
sequenceDiagram
  actor Athlete
  participant App as Fitness App
  participant Health as Apple Health
  participant Repo as GitHub repo
  participant Planner as Claude routine
  Planner->>Repo: commit plans/2026-W52.json (Sun evening)
  App->>Repo: fetch new plan when online
  Athlete->>App: start Monday session (offline)
  loop each set
    Athlete->>App: log reps, load, RPE
    App-->>Athlete: rest timer, alert when rest ends
  end
  Athlete->>App: finish week, fill in check-in
  App->>Health: read sleep and body weight for the week
  App->>Repo: commit reports/2026-W52.json
  Planner->>Repo: read report, generate plans/2026-W53.json
```

### Undesired-behaviour scenarios (to feed obstacle analysis in Phase 5)

- U1: The planner runs before the report is uploaded, so the next plan ignores the last week.
- U2: The plan arrives malformed or uses a new ID for an existing exercise, so history is split.
- U3: The app is force-quit mid-session, and logged sets are lost.
- U4: The athlete never opens the app at week end, so no report is sent.
- U5: The HealthKit permission is denied, so the report has no sleep or weight data.
- U6: The GitHub token leaks, exposing health data.

## 2.8 Open questions

Questions 1, 2 and 4 were resolved in Phase 3 (see the decision log, §3.7). Question 3 is still open.

1. Does the athlete accept moving the weekly activity from a claude.ai chat to a Claude Code routine (I6a)? This is the main decision for Phase 3.
2. At what day and time does the planner run? The report deadline depends on it (U1).
3. Units: kg only, or kg/lb?
4. Is a Mac available for building (Xcode)? Is a paid Apple Developer membership acceptable? Free provisioning profiles expire after 7 days.
