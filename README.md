# fitness-app
An app for tracking fitness activities

## Development setup

```bash
brew install xcodegen
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
xcodegen generate
open FitnessApp.xcodeproj
```

Simulator builds need no signing. For device builds, copy `Local.xcconfig.example` to `Local.xcconfig` (git-ignored) and set your `DEVELOPMENT_TEAM`.

## Tests

```bash
xcodebuild test -project FitnessApp.xcodeproj -scheme FitnessApp -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
swift test --package-path FitnessCore
```
