# Phase 1 — Initiation: Scoping the Problem

> Purpose: define the project goals (desired impact on the world), the project scope
> (which parts of the world must be understood and may change), and the stakeholders.

## 1.1 Project goals

Stated as domain goals: desired properties of the world, not features of the app.

| ID | Goal | Kind |
|----|------|------|
| G0 | The athlete's training must keep progressing week over week (strength, volume, consistency). | Top-level, soft |
| G1 | Each week, the athlete must have that week's plan in hand before their first session of the week. | Achieve |
| G2 | Every set the athlete performs must be recorded accurately (exercise, reps, load, effort). | Maintain |
| G3 | Before generating the next plan, the planner must know what was actually performed, how the athlete recovered (sleep, body weight), and how the athlete felt. | Achieve |
| G4 | Each new plan should adapt to the previous week's performance, recovery and notes. | Achieve (planner's responsibility) |
| G5 | Recording a workout must not disrupt the workout itself (no connectivity dependence, rest timing handled for the athlete). | Maintain, soft |
| G6 | The athlete should be able to see their own progress over time (personal records, trends). | Soft (motivation) |
| G7 | The athlete's training and health data must not be disclosed to anyone the athlete has not chosen. | Avoid |

**Explicitly out of scope:** all social-network features (feeds, followers, likes, sharing
workouts with other users, public profiles).

## 1.2 Project scope — work boundary

The work to be supported is the **weekly training loop**: planning → training → reporting → re-planning.

```mermaid
flowchart LR
  classDef machine fill:#1f6feb,color:#fff,stroke:#0b3d91,stroke-width:3px,font-weight:bold

  subgraph WB["Work boundary: weekly training loop"]
    direction LR
    Athlete(["Athlete (person)"])
    Planner["Claude Weekly Planner (scheduled Claude activity)"]
    App["Fitness App (iPhone)"]:::machine
    Health["Apple Health"]
    Store["Plan/Report Exchange (channel TBD in Phase 3)"]
  end
  Watch["Apple Watch / smart scale (data sources)"]
  Gym["Gym equipment"]

  Planner -- "publish weekly plan" --> Store
  Store -- "weekly report" --> Planner
  App <-- "plan / report" --> Store
  Athlete <-- "logging UI, timer alerts" --> App
  App -- "read sleep, body weight" --> Health
  Watch -- "samples" --> Health
  Athlete -- "lifts" --> Gym
  style WB stroke-dasharray: 6 4
```

Inside the boundary: the athlete's weekly cycle, the Claude planner, the exchange channel,
Apple Health as a data source. Outside: how sleep/weight are measured (Watch, scale), gym
equipment, nutrition, medical care.

## 1.3 Stakeholders (stakeholder onion)

One person plays several roles; the onion keeps the roles separate because their concerns differ.

```mermaid
flowchart TB
  subgraph L3["Wider environment"]
    direction TB
    Apple["Apple: App Store and HealthKit policies, developer program"]
    GitHubInc["GitHub: custodian of exchanged data (if chosen)"]
    Anthropic["Anthropic: availability and capabilities of Claude scheduled activities"]
    subgraph L2["Containing system"]
      direction TB
      Planner["Claude Weekly Planner: actor, not a stakeholder"]
      Coach["Future: physio or coach reading reports (not planned)"]
      subgraph L1["Our system (operators)"]
        direction TB
        Athlete["Athlete: uses the app in the gym"]
        subgraph L0["The machine"]
          App["Fitness App"]
        end
      end
    end
  end
  Owner["Product owner and developer: the same person; builds and maintains the app, writes the planner prompt"]
  Owner -.-> L1
```

| Stakeholder / role | Interest | Main concerns |
|--------------------|----------|---------------|
| Athlete (user) | Progress (G0) | Fast logging, works offline, rest timer, sees PRs |
| Product owner (same person) | Plans adapt to real data (G3, G4) | Reliable weekly exchange with Claude |
| Developer / maintainer (same person) | Low build and maintenance effort | Develops on Windows; iOS needs macOS/Xcode; no server to run |
| Apple | Platform rules | HealthKit permission and privacy rules; app signing |
| GitHub / Anthropic | Service providers | Terms, availability, data custody |

## 1.4 Initial glossary

| Term | Definition |
|------|------------|
| Plan (weekly plan) | Claude's prescription for one ISO week: sessions, exercises, target sets. |
| Session | One gym visit's planned or performed workout. |
| Exercise | A movement (e.g. barbell bench press) identified by a stable ID. |
| Set | One bout of an exercise: reps, load, effort (RPE), rest afterwards. |
| RPE | Rate of Perceived Exertion, 1–10 scale. |
| Report (weekly report) | What the app sends back: performed sessions, health data, subjective notes. |
| PR | Personal record: best performance for an exercise (e.g. heaviest load, best estimated 1RM). |
| Week | ISO 8601 week, Monday to Sunday, in the athlete's local time zone (assumption, see Phase 2). |
