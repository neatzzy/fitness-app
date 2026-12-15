# R1 Engineering Design — Fitness App

Status: approved by the athlete 2026-12-15

## Intent

Build release R1 (docs/03-decision.md §3.5): one full weekly loop works end to end —
plan arrives → sessions logged offline with rest timer → report delivered → next plan generated.
The *what* is settled in docs/01–06. This document settles the *how*: project structure,
tooling, engineering process, and the order of work.

Process follows *Engineering Software as a Service* (Fox & Patterson, saasbook.info):
Agile iterations delivering vertical slices, user stories with BDD acceptance tests,
TDD (red–green–refactor), small branch-per-story pull requests, CI, code review, DRY/SOFA code.

## Goals, non-goals, anti-goals

- **Goals:** every R1 requirement (R1–R20, R22–R23, Q1–Q4) traced to a story, a test and a PR;
  `main` always builds and passes tests; each iteration ends with something the athlete can run on the phone.
- **Non-goals:** story points/velocity tracking (single developer), R2 features (charts, kg/lb),
  App Store distribution, Apple Watch, any social feature.
- **Anti-goals:** a server; a third-party runtime dependency where an Apple framework suffices;
  logic in SwiftUI views that can only be tested through the UI.

## Constraints

- C1 Local Mac, Xcode 27.3, iOS 27.3 simulator. Active developer dir must point at Xcode
  (`sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`, or `DEVELOPER_DIR`).
- C2 Free provisioning, weekly re-install: the bundle ID must never change (OQ5).
- C3 Single user, no server; GitHub token in Keychain.

## Approaches considered

| | Approach | Trade-off | Outcome |
|-|----------|-----------|---------|
| A | XcodeGen `project.yml` + local Swift package `FitnessCore`; `.xcodeproj` generated, git-ignored | Readable diffs, no pbxproj conflicts, fast `swift test` for core; one brew tool, CI must generate | **Chosen by the athlete** |
| B | Committed `.xcodeproj` + local package | No extra tool; pbxproj hand-written by an agent, opaque to review | Rejected |
| C | Swift Playgrounds `.swiftpm` app | HealthKit entitlements and UI test targets awkward/unsupported | Rejected |

## Architecture

```
project.yml                    XcodeGen spec (app + UI test targets)
FitnessCore/                   Swift package, no UIKit/SwiftUI/HealthKit imports
  Sources/FitnessCore/
    Contract/                  Plan, Report Codable models (contract v1, §4.4)
    Validation/                PlanValidator (R2 rules) → [ValidationError] with athlete-facing text
    Calendar/                  ISO week helpers (local time zone, Calendar(identifier: .iso8601))
    Progress/                  PR rules (R19, Epley ≤ 12 reps)
    Report/                    ReportBuilder: logged sessions + check-in + health samples → Report
  Tests/FitnessCoreTests/      Swift Testing, fixed fixtures
FitnessApp/                    iOS app target (SwiftUI)
  Persistence/                 SwiftData models; explicit save() before a set shows completed (R7)
  Health/                      HealthKit reader behind a protocol (fakeable)
  Sync/                        GitHub Contents API client behind a protocol (fakeable), URLSession
  Notifications/               UNUserNotificationCenter wrapper (rest timer, check-in reminder)
  Features/                    Screens: Plan, Session, History, Check-in, Settings
FitnessAppUITests/             XCUITest: one test per §4.5 Gherkin scenario
.github/workflows/ci.yml       macOS runner: swift-format lint, swift test, xcodegen, xcodebuild test
```

Rule: anything decidable without iOS frameworks lives in `FitnessCore` and is unit-tested there.
The app layer adapts frameworks to core types; it is thin and covered by UI scenarios.

Decided calls (mine, correct me):
- Bundle ID `io.github.neatzzy.FitnessApp`, fixed forever (C2).
- Deployment target iOS 18.0 (SwiftData + `@Observable` mature; well below the athlete's likely iOS).
- Swift 6 language mode, strict concurrency.
- Formatting/lint: `swift format` bundled with the toolchain — no SwiftLint dependency.
- Unknown JSON fields are ignored on decode (§6.3).
- Signing team ID lives in a git-ignored `Local.xcconfig`, never committed; the simulator and CI build unsigned.
- CI uses the newest Xcode the GitHub macOS runner offers; if it lags behind 27.3, the deployment target (18.0) keeps builds compatible.

## Engineering process

- **Stories:** one GitHub issue per user story, written *As an athlete, I want…, so that…*,
  body = the Gherkin scenario(s) from §4.5 (or new ones for requirements lacking one) + requirement IDs.
- **BDD + TDD loop per story:** write the failing acceptance test (XCUITest or core test) → write failing
  unit tests → make them pass → refactor → acceptance test passes.
- **Branches & PRs:** `feat/<issue>-<slug>` off `main`; Conventional Commits; PR links its issue,
  lists requirement IDs and verification evidence; CI green before squash-merge; review before merge.
- **Definition of done:** acceptance scenario passes; CI green; docs/04 traceability still true
  (update docs in the same PR per §6.2); runs on simulator.
- **Iterations:** each ends with a build installed on the athlete's phone.

## Iteration plan (vertical slices)

| It | Stories | Requirements | Demo at end |
|----|---------|--------------|-------------|
| 0 | Walking skeleton: project.yml, FitnessCore, CI, issue/PR templates; app launches showing "No plan yet" | — | App runs on simulator and phone; CI green |
| 1 | Paste a plan and see the week | R2, R3, R4, Q4 + "Malformed plan is rejected" | Paste §4.4 example, see sessions |
| 2 | Log sets offline, durable | R5–R8, Q1, Q2, Q3, Q4 + "Set survives a force-quit" | Log a session in airplane mode, kill app, data intact |
| 3 | Rest timer | R9–R11, Q4 + "Alert while phone is locked" | Notification after rest |
| 4 | History and PRs | R19, R20, Q4 + "New heaviest load" | PR badge on heavier set |
| 5 | Weekly check-in and report export | R12–R15, R17, R18, Q4 + "HealthKit access denied" | Copy report JSON |
| 6 | GitHub sync + planner prompt | R1, R16, R22, R23, I7, Q4 + "Valid new plan is downloaded", "Upload while offline" | Full loop with the Claude Code routine |

Rationale for order: paste import (fallback B) delivers plan viewing without a token or network,
so the riskiest UX (logging) is exercised early; sync comes last because it depends on the report
format being real and on the routine check (OQ1).

## Left to the builder

- SwiftData model shapes, screen layouts, naming inside modules.
- Exact CI runner image and caching.
- Whether a requirement's acceptance test is UI-level or core-level when both are possible
  (prefer core-level; UI only for scenarios that are inherently UI/OS: force-quit, notification).
