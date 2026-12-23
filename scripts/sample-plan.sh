#!/bin/bash
# Prints docs/planner/sample-plan.json moved to the current ISO week, because the app rejects past weeks.
set -euo pipefail
cd "$(dirname "$0")/.."

day() { date -v-monday -v+"$1"d +%F; }

sed -e "s/2026-W51/$(date +%G-W%V)/g" \
    -e "s/2026-12-14/$(day 0)/g" \
    -e "s/2026-12-16/$(day 2)/g" \
    -e "s/2026-12-18/$(day 4)/g" \
    docs/planner/sample-plan.json
