# fitness-app

An iPhone training log for one athlete: Claude writes a weekly plan, the app shows it and will log the training, and the next plan adapts. See [the destination](docs/00-destination.md), [the requirements](docs/README.md) and [how to import a plan](docs/planner/plan-json-instructions.md).

## Development setup

```bash
brew install xcodegen
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcodegen generate
open FitnessApp.xcodeproj
```

Without sudo, prefix commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` instead of running `xcode-select -s`.

Simulator builds need no signing. For device builds, copy `Local.xcconfig.example` to `Local.xcconfig` (git-ignored) and set your `DEVELOPMENT_TEAM`.

## Checks

```bash
scripts/check.sh fast   # lint and core tests
scripts/check.sh        # the above plus app and UI tests on a simulator, as in CI
```

To fix formatting in place:

```bash
swift format --in-place --recursive FitnessCore FitnessApp FitnessAppTests FitnessAppUITests
```
