# Iteration 0 — Walking Skeleton Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A thin end-to-end slice through every layer: `FitnessCore` logic → SwiftUI app → UI test → CI. The app launches showing the current ISO week and "No plan yet".

**Architecture:** XcodeGen `project.yml` generates a git-ignored `FitnessApp.xcodeproj` with an iOS app target and a UI-test target, both depending on the local Swift package `FitnessCore`. The package holds pure logic (`IsoWeek`). GitHub Actions on macOS lints, unit-tests the package, generates the project and runs UI tests.

**Tech Stack:** Swift 6 (language mode 6, strict concurrency), Swift Testing, SwiftUI, XCUITest, XcodeGen 2.49+, `swift format` (bundled with toolchain), GitHub Actions, `gh` CLI.

**Spec:** `docs/superpowers/specs/2026-12-15-r1-engineering-design.md` (requirements background: `docs/01`–`06`).

## Global Constraints

- Bundle ID `io.github.neatzzy.FitnessApp` — never changes (C2/OQ5).
- iOS deployment target `18.0`; `SWIFT_VERSION = 6`; strict concurrency complete.
- `FitnessCore` imports only Foundation (no UIKit/SwiftUI/HealthKit).
- No third-party runtime dependencies. Dev tool: XcodeGen only.
- `FitnessApp.xcodeproj/` and `Local.xcconfig` are git-ignored; signing team only in `Local.xcconfig`.
- Week = ISO 8601 week, Monday–Sunday, athlete's **local** time zone. String form `^\d{4}-W\d{2}$` (e.g. `2026-W52`).
- Local commands need Xcode active: prefix with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` until `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` is run.
- Conventional Commits; all work on branch `feat/iteration-0-walking-skeleton`, one PR to `main`.
- Simulator for local runs: `iPhone 18 Pro`.
- UX/UI follows Apple Human Interface Guidelines (developer.apple.com/design/human-interface-guidelines): standard SwiftUI system components over custom ones; system text styles only (Dynamic Type); semantic system colors (light/dark mode); SF Symbols for icons; empty states use `ContentUnavailableView`; navigation via `NavigationStack` with a navigation title; every interactive or informative element has a meaningful VoiceOver label.

## Review Focus

1. Late Sunday night local vs UTC: 2026-12-20 23:30 in `America/Sao_Paulo` is already Monday in UTC; week must be `2026-W51`, not W52. → Task 1 test `weekUsesLocalTimeZone`.
2. 53-week years: `2026-W53` valid, `2025-W53` invalid; 2027-01-03 belongs to `2026-W53`. → Task 1 tests.
3. Malformed week strings from a future plan file: `2026-w52`, ` 2026-W52`, `2026-W00`, `2026-W5`, `26-W52` → `nil`, never crash. → Task 1 test `rejectsMalformed`.
4. Fresh clone with no `Local.xcconfig`: project must still generate and build for simulator. → Task 2 verification on a clean checkout.
5. CI runner lacks an `iPhone 18 Pro` simulator: test step must pick an available iPhone, not hard-code the name. → Task 3 workflow.

---

### Task 1: `FitnessCore` package with `IsoWeek`

**Files:**
- Create: `FitnessCore/Package.swift`
- Create: `FitnessCore/Sources/FitnessCore/Calendar/IsoWeek.swift`
- Test: `FitnessCore/Tests/FitnessCoreTests/IsoWeekTests.swift`
- Create: `.gitignore` (`.build/`, `FitnessApp.xcodeproj/`, `Local.xcconfig`, `DerivedData/`, `.DS_Store`, `*.xcuserstate`)
- Add to branch: `docs/superpowers/specs/2026-12-15-r1-engineering-design.md`, this plan

**Interfaces:**
- Produces:
  ```swift
  public struct IsoWeek: Hashable, Sendable, CustomStringConvertible {
      public let year: Int
      public let week: Int
      public init?(_ string: String)                                   // strict "YYYY-Www", week valid for that year
      public init(containing date: Date, timeZone: TimeZone = .current)
      public var description: String                                   // "2026-W01" (zero-padded)
  }
  ```
  Package: `swift-tools-version: 6.0`, platforms `.iOS(.v18), .macOS(.v15)`, library product `FitnessCore`.

- [ ] **Step 1: Branch and add docs**

```bash
git switch -c feat/iteration-0-walking-skeleton
```

- [ ] **Step 2: Write failing tests** (Swift Testing; helper `date("2026-12-20T23:30:00-03:00")` via `ISO8601DateFormatter`)

```swift
@Test func parsesAndFormats() {
    let w = IsoWeek("2026-W52")
    #expect(w?.year == 2026 && w?.week == 52)
    #expect(IsoWeek("2027-W01")?.description == "2027-W01")
}
@Test func knowsWeek53Years() {
    #expect(IsoWeek("2026-W53") != nil)
    #expect(IsoWeek("2025-W53") == nil)
}
@Test(arguments: ["2026-w52", " 2026-W52", "2026-W00", "2026-W5", "26-W52", "2026-W52 ", ""])
func rejectsMalformed(_ s: String) { #expect(IsoWeek(s) == nil) }

@Test func weekOfDateAtYearBoundaries() {
    let utc = TimeZone(identifier: "UTC")!
    #expect(IsoWeek(containing: date("2026-12-31T12:00:00Z"), timeZone: utc).description == "2026-W53")
    #expect(IsoWeek(containing: date("2027-01-03T12:00:00Z"), timeZone: utc).description == "2026-W53")
    #expect(IsoWeek(containing: date("2027-01-04T12:00:00Z"), timeZone: utc).description == "2027-W01")
    #expect(IsoWeek(containing: date("2024-12-30T12:00:00Z"), timeZone: utc).description == "2025-W01")
}
@Test func weekUsesLocalTimeZone() {
    let instant = date("2026-12-20T23:30:00-03:00")
    #expect(IsoWeek(containing: instant, timeZone: TimeZone(identifier: "America/Sao_Paulo")!).description == "2026-W51")
    #expect(IsoWeek(containing: instant, timeZone: TimeZone(identifier: "UTC")!).description == "2026-W52")
}
```

- [ ] **Step 3: Run, expect failure**

Run: `cd FitnessCore && swift test`
Expected: build error `cannot find 'IsoWeek' in scope`.

- [ ] **Step 4: Implement `IsoWeek`**

Use `Calendar(identifier: .iso8601)` with the given `timeZone`; `yearForWeekOfYear` + `weekOfYear`. Parse with `Regex` `^\d{4}-W\d{2}$` (`wholeMatch`), then valid iff `1...weeksIn(year)`; weeks in year = `weekOfYear` of Dec 28 of that year.

- [ ] **Step 5: Run, expect pass**

Run: `cd FitnessCore && swift test`
Expected: all `IsoWeekTests` pass, 0 failures.

- [ ] **Step 6: Commit**

```bash
git add .gitignore FitnessCore docs/superpowers
git commit -m "feat(core): add IsoWeek with local-time-zone week computation"
```

### Task 2: App target via XcodeGen, launch screen, UI test

**Files:**
- Create: `project.yml`
- Create: `Config/App.xcconfig` (contains `#include? "../Local.xcconfig"`)
- Create: `Local.xcconfig.example` (`DEVELOPMENT_TEAM = YOUR_TEAM_ID`)
- Create: `FitnessApp/FitnessApp.swift` (`@main` App → `PlanScreen()`)
- Create: `FitnessApp/Features/Plan/PlanScreen.swift`
- Test: `FitnessAppUITests/LaunchTests.swift`
- Modify: `README.md` (dev setup: `brew install xcodegen`, `xcode-select`, `xcodegen generate`, copy `Local.xcconfig.example` for device builds, test commands)

**Interfaces:**
- Consumes: `IsoWeek(containing:)`, `IsoWeek.description` from Task 1.
- Produces: scheme `FitnessApp` (app + `FitnessAppUITests`); `PlanScreen` is a `NavigationStack` with navigation title `"Week \(IsoWeek(containing: .now))"` and, as its content, `ContentUnavailableView("No plan yet", systemImage: "calendar", description: Text("Paste or sync this week's plan to get started."))` (HIG empty state).

`project.yml` decisions: `name: FitnessApp`; `options.deploymentTarget.iOS: "18.0"`; `packages: FitnessCore: { path: FitnessCore }`; target `FitnessApp` (application, iOS, sources `FitnessApp`, dependency package `FitnessCore`, `configFiles` both configs → `Config/App.xcconfig`, settings `PRODUCT_BUNDLE_IDENTIFIER: io.github.neatzzy.FitnessApp`, `GENERATE_INFOPLIST_FILE: YES`, `INFOPLIST_KEY_UILaunchScreen_Generation: YES`, `SWIFT_VERSION: 6`, `SWIFT_STRICT_CONCURRENCY: complete`, `MARKETING_VERSION: 0.1.0`, `CURRENT_PROJECT_VERSION: 1`); target `FitnessAppUITests` (bundle.ui-testing, `TEST_TARGET_NAME: FitnessApp`); scheme `FitnessApp` testing both `FitnessAppUITests` and package tests `FitnessCoreTests`.

- [ ] **Step 1: Write failing UI test**

```swift
@MainActor final class LaunchTests: XCTestCase {
    func testLaunchShowsCurrentWeekAndNoPlan() {
        let app = XCUIApplication(); app.launch()
        XCTAssertTrue(app.staticTexts["No plan yet"].waitForExistence(timeout: 5))
        let week = app.navigationBars.matching(NSPredicate(format: "identifier MATCHES %@", "^Week \\d{4}-W\\d{2}$"))
        XCTAssertTrue(week.firstMatch.waitForExistence(timeout: 5))
    }
}
```

- [ ] **Step 2: Generate and run, expect failure**

Run: `xcodegen generate && xcodebuild test -project FitnessApp.xcodeproj -scheme FitnessApp -destination 'platform=iOS Simulator,name=iPhone 18 Pro'`
Expected: `testLaunchShowsCurrentWeekAndNoPlan` fails (texts missing), or build fails until `PlanScreen` exists.

- [ ] **Step 3: Implement `PlanScreen`** — per Interfaces above; no custom fonts, colors or sizes (HIG, Dynamic Type, Q4).

- [ ] **Step 4: Run, expect pass**

Same command. Expected: `** TEST SUCCEEDED **`, UI test and `FitnessCoreTests` pass.

- [ ] **Step 5: Commit**

```bash
git add project.yml Config Local.xcconfig.example FitnessApp FitnessAppUITests README.md
git commit -m "feat(app): add XcodeGen app target showing current week and empty plan"
```

- [ ] **Step 6: Verify clean-clone build (Review Focus 4)**

Run (`$SCRATCH` = session scratchpad dir): `git clone --branch feat/iteration-0-walking-skeleton . "$SCRATCH/fa-clone" && cd "$SCRATCH/fa-clone" && xcodegen generate && xcodebuild build -project FitnessApp.xcodeproj -scheme FitnessApp -destination 'generic/platform=iOS Simulator'`
Expected: `** BUILD SUCCEEDED **` with no `Local.xcconfig` present. Delete the clone afterwards.

### Task 3: Lint and CI

**Files:**
- Create: `.swift-format` (defaults; `lineLength: 120`, `indentation.spaces: 4`)
- Create: `.github/workflows/ci.yml`
- Modify: any sources `swift format --in-place` changes

**Interfaces:**
- Consumes: scheme `FitnessApp`, package `FitnessCore` from Tasks 1–2.
- Produces: required check named `ci` for PRs.

Workflow decisions: triggers `pull_request` and `push` to `main`; `concurrency: { group: ci-${{ github.ref }}, cancel-in-progress: true }`; one job `ci` on `macos-latest`; steps: checkout → `sudo xcode-select -s` the newest `/Applications/Xcode_*.app` → `brew install xcodegen` → `swift format lint --strict --recursive FitnessCore FitnessApp FitnessAppUITests` → `swift test --package-path FitnessCore` → `xcodegen generate` → pick simulator: `UDID=$(xcrun simctl list devices available -j | jq -r '[.devices[][] | select(.name | startswith("iPhone"))][0].udid')` → `xcodebuild test ... -destination "id=$UDID"`.

- [ ] **Step 1: Lint locally, expect findings or clean**

Run: `swift format lint --strict --recursive FitnessCore FitnessApp FitnessAppUITests`
Expected: either clean or a list of warnings; then `swift format --in-place --recursive …` and rerun until clean (exit 0).

- [ ] **Step 2: Write workflow, push branch, open draft PR**

```bash
git add .swift-format .github/workflows/ci.yml FitnessCore FitnessApp FitnessAppUITests
git commit -m "ci: add swift-format lint, package tests and UI tests on macOS"
git push -u origin feat/iteration-0-walking-skeleton
gh pr create --draft --title "feat: iteration 0 walking skeleton" --body-file <PR body per template in Task 4>
```

- [ ] **Step 3: Verify CI**

Run: `gh pr checks --watch`
Expected: `ci` pass. If the runner's Xcode cannot build the iOS 18 target or lacks an iPhone simulator, fix the workflow — do not drop the UI test step.

### Task 4: Story and PR templates, R1 backlog, device install

**Files:**
- Create: `.github/ISSUE_TEMPLATE/user-story.md` (sections: *As an athlete, I want…, so that…*; Requirements (IDs); Acceptance scenarios (Gherkin); Iteration)
- Create: `.github/pull_request_template.md` (Closes #; Requirements; Verification evidence; Docs updated per docs/06 §6.2 — yes/n.a.)

**Interfaces:**
- Consumes: iteration table in the spec.
- Produces: GitHub labels `iteration-1` … `iteration-6`, `user-story`; one issue per iteration row 1–6 of the spec, body from the template with the spec's requirement IDs and the §4.5 scenarios named there.

- [ ] **Step 1: Commit templates and push**

```bash
git add .github/ISSUE_TEMPLATE .github/pull_request_template.md
git commit -m "chore: add user-story issue and pull request templates"
git push
```

- [ ] **Step 2: Create labels and the six R1 story issues**

Run: `gh label create iteration-N …` ×6, `gh label create user-story`, then `gh issue create --label user-story,iteration-N --title "<story>" --body-file <file>` ×6.
Expected: `gh issue list --label user-story` shows 6 open issues.

- [ ] **Step 3: Device install (athlete, manual)**

Athlete copies `Local.xcconfig.example` → `Local.xcconfig` with their team ID, runs on iPhone from Xcode. Expected: app shows this week's ISO week and "No plan yet". Record in PR body. This also starts the OQ5 clock (re-install in 7 days).

- [ ] **Step 4: Ready PR and merge after review**

Run: `gh pr ready && gh pr checks --watch`, then squash-merge once reviewed.
Expected: `main` contains iteration 0; `ci` green on `main`.
