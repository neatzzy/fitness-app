# Fitness app

iPhone training log: SwiftUI + SwiftData, Swift 6, iOS 18+. Where it is going: [docs/00-destination.md](docs/00-destination.md). Requirements and their IDs: [docs/README.md](docs/README.md).

## Checks

```bash
scripts/check.sh fast   # lint and core tests, seconds; run after every change
scripts/check.sh        # adds app and UI tests on a simulator; run before every commit that touches the app
```

CI runs the same script. It picks the newest iPhone simulator; set `SIMULATOR_ID` to choose another. After adding or removing a file, run `xcodegen generate` before using Xcode.

## Code

- Logic that needs no iOS framework goes in `FitnessCore` with a unit test. `FitnessApp` stays thin; test its storage in `FitnessAppTests`. Use `FitnessAppUITests` only for acceptance scenarios that need the UI.
- UI follows Apple's Human Interface Guidelines: system components, text styles and colours, and VoiceOver labels that read naturally. Look at a changed screen in light mode, dark mode and the largest accessibility text size.
- XCUITest cannot trigger the system `PasteButton`. With `FITNESS_PASTES` set, a plain button feeds the same handler, so check the real button on the iPhone when paste code changes.
- `FITNESS_NOW` (ISO 8601 instant) fixes the clock and `FITNESS_IN_MEMORY_STORE=1` avoids the disk. `FITNESS_STORE_PATH` opens a given store file.
- The bundle ID never changes. Installed data depends on it.

## Product

- The athlete owns the requirements and acceptance scenarios. Draft them if useful, but do not treat them as agreed or change docs 01–06 in meaning without asking.
- This repository is public. Never commit real plans, reports, health data or tokens.
- Work one issue per branch with one short spec. Keep progress and open points in the issue, the PR or docs/05 §5.5, not in local-only files.
