#!/bin/bash
# Runs the checks CI runs: "fast" is lint and core tests, "app" is the simulator tests, no argument is both.
set -euo pipefail
cd "$(dirname "$0")/.."

mode=${1:-full}
[[ $mode =~ ^(full|fast|app)$ ]] || { echo "usage: scripts/check.sh [fast|app]" >&2; exit 2; }

if [[ -z ${DEVELOPER_DIR:-} && $(xcode-select -p) == */CommandLineTools ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

if [[ $mode != app ]]; then
    swift format lint --strict --recursive FitnessCore FitnessApp FitnessAppTests FitnessAppUITests
    swift test --package-path FitnessCore
    scripts/sample-plan.sh | jq -e --arg week "$(date +%G-W%V)" '.isoWeek == $week' >/dev/null
fi
[[ $mode != fast ]] || exit 0

xcodegen generate
simulator=${SIMULATOR_ID:-$(xcrun simctl list devices available -j | jq -er '
    [.devices | to_entries[] | select(.key | contains("SimRuntime.iOS-"))
      | .version = (.key | capture("iOS-(?<v>[0-9]+(-[0-9]+)*)").v | split("-") | map(tonumber))
      | select(.version[0] >= 18)]
    | sort_by(.version) | reverse
    | [.[].value[] | select(.name | startswith("iPhone"))][0].udid')} \
    || { echo "error: no available iPhone simulator with iOS 18 or later" >&2; exit 1; }
echo "Simulator: $simulator"
xcodebuild test -project FitnessApp.xcodeproj -scheme FitnessApp -destination "id=$simulator" -quiet
