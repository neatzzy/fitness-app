# Product destination

Where the product is going, on one page. It summarises docs 01–06 and the R1 engineering design; if they disagree, those documents win.

## Destination

An athlete trains from a weekly plan written by Claude, logs every set on their iPhone without the app getting in the way, and the next plan adapts to what they really did, how they recovered and how they felt. The loop runs every week with almost no manual work.

**Planning → training → reporting → re-planning.**

It serves one athlete, who is also the product owner and developer. Progress in training (G0) is the measure of success, not the number of features.

## We have arrived at R1 when

One full weekly loop has worked in real use:

1. The week's plan is on the phone before the first session (G1).
2. Every set is logged offline and survives a force-quit (G2, G5); a set done as planned takes one tap (Q1).
3. The rest timer alerts with the phone locked (G5).
4. The athlete sees their history and personal records (G6).
5. The weekly report, with check-in, sleep and body weight, reaches the planner before it plans again (G3).
6. The next plan reflects that report (G4).
7. Training and health data has gone only where the athlete chose (G7).

## Route

| Iteration | Issue | What the athlete can do at the end | Status (2026-12-23) |
|---|---|---|---|
| 0 | PR #1 | Open the app on the phone | Merged |
| 1 | #2 | Paste a plan and see the week | In progress |
| 2 | #3 | Log sets offline, durably | Not started |
| 3 | #4 | Get a rest alert | Not started |
| 4 | #5 | See history and personal records | Not started |
| 5 | #6 | Check in and export the weekly report | Not started |
| 6 | #7 | Sync plans and reports through GitHub | Not started |

R2 follows 2–4 weeks of real use: trend charts, a kg/lb toggle and polish.

## Fixed points

- iPhone only, SwiftUI, Apple Human Interface Guidelines.
- No server, and no third-party runtime dependency where an Apple framework is enough.
- The plan and report JSON contract is versioned (docs/04 §4.4, docs/06 §6.3).
- The bundle ID never changes, so data has a chance of surviving the weekly re-install.
- Health data is limited to sleep duration and body weight.

## Not on the route

Social features, ever. For now: Apple Watch app, writing workouts to Apple Health, App Store distribution.
