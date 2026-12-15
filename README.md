# fitness-app
An app for tracking fitness activities

## Development setup

```bash
brew install xcodegen
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcodegen generate
open FitnessApp.xcodeproj
```

Without sudo, prefix commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` instead of running `xcode-select -s`.

Simulator builds need no signing. For device builds, copy `Local.xcconfig.example` to `Local.xcconfig` (git-ignored) and set your `DEVELOPMENT_TEAM`.

## Tests

```bash
xcodebuild test -project FitnessApp.xcodeproj -scheme FitnessApp -destination 'platform=iOS Simulator,name=<iPhone name>'
swift test --package-path FitnessCore
```

Pick any available iPhone for `<iPhone name>` from `xcrun simctl list devices available`.

## Lint

```bash
swift format lint --strict --recursive FitnessCore FitnessApp FitnessAppUITests
swift format --in-place --recursive FitnessCore FitnessApp FitnessAppUITests
```

The first command checks (as CI does); the second fixes formatting in place.
