# Phase 3 — Decision: Scoping the Solution

> Purpose: decide which ideas from Phase 2 to implement, using expected impact on goals
> and expected cost, and plan releases.
>
> **Status: agreed with the athlete on 2026-12-15.** See §3.7 for the decision log.

## 3.1 Decision D1 — Plan/report exchange channel

This is the central conflict of the project: the plan **arrives today as a claude.ai chat
message**, but the **preferred channel is a private GitHub repo**. A chat-based scheduled
activity is assumed unable to read or commit repository files (DA8), so both cannot hold at once.

### Options

| Criterion (goal) | A: Claude Code routine + GitHub repo | B: Chat + paste/share JSON | C: Own backend + MCP |
|---|---|---|---|
| Report reliably reaches planner (G3) | Automatic once uploaded | Depends on athlete pasting every week | Automatic |
| Plan reliably reaches athlete (G1) | Automatic sync | Manual copy each week | Automatic |
| Weekly manual effort | None (beyond the check-in) | 2 copy/paste steps | None |
| Build cost | Low: GitHub Contents API, no server | Lowest: share sheet + clipboard | High: server, auth, hosting, MCP |
| Running cost / maintenance | None (private repo free) | None | Hosting + upkeep |
| Privacy (G7) | Health data stored at GitHub, private repo, fine-grained token | Data passes through chat history at Anthropic | Self-hosted; most control |
| Change to world-as-is | Planner moves from claude.ai chat to a Claude Code routine; prompt rewritten | Prompt rewritten to emit JSON | Planner reconfigured to call MCP tools |
| Matches stated preference | Yes | No | No |

Qualitative impact on goals: `++` strong positive, `+` positive, `−` negative.

| | G1 | G3 | G4 | G5 | G7 | Cost |
|-|----|----|----|----|----|------|
| A | ++ | ++ | ++ | 0 | + | Low |
| B | + | − | + | 0 | + | Lowest |
| C | ++ | ++ | ++ | 0 | ++ | High |

### Recommendation

**Choose A as the primary channel, and keep B as a fallback import/export.**

- A satisfies G1 and G3 with no weekly manual steps, matches the stated preference, and needs no server.
- B costs little (paste a JSON plan in; copy a JSON report out). It covers a failed routine, an expired token, or a week where the athlete wants to use the chat.
- C is rejected: hosting and auth cost far exceeds the benefit for a single user.

**Precondition:** verify DA8 and that a Claude Code routine on the athlete's plan can run
weekly with read/write access to a private repo. If either fails, B becomes the primary channel.

## 3.2 Decision D2 — Report timing

The planner must read the report before it generates the next plan (U1).

**Proposed:**
- The week closes Sunday 23:59 local time.
- The athlete is prompted for the check-in from Sunday 18:00.
- The report is uploaded as soon as the check-in is submitted and the phone is online.
- The planner routine runs **Monday 05:00 local time**. If no report exists for the previous week, it plans anyway and says so in the plan notes.

## 3.3 Decision D3 — Health data scope

Send **sleep duration per night** and **body-weight measurements** only. Heart rate, HRV and
active energy are deliberately excluded (not requested; less sensitive data leaves the device).

## 3.4 Feature prioritisation (MoSCoW)

| Idea | Feature | Priority | Release |
|------|---------|----------|---------|
| I1 | View weekly plan; log sets against it; substitute/skip/add exercises | Must | R1 |
| I2 | Fully offline, local persistence; no data loss on app kill | Must | R1 |
| I3 | Automatic rest timer + local notification | Must | R1 |
| I5, I8 | Weekly report with subjective check-in, sleep and weight | Must | R1 |
| I6a | GitHub sync (plan in, report out) | Must | R1 |
| I7 | Versioned JSON contract + updated planner prompt | Must | R1 |
| I6b | Paste/share import of plan; copy/share export of report | Should | R1 |
| I4 | Exercise history and PRs | Must (stated must-have) | R1 |
| I4 | Trend charts (top set, estimated 1RM, weekly volume) | Should | R2 |
| — | kg/lb unit toggle | Could | R2 |
| I9 | Write workouts to Apple Health | Won't (now) | — |
| I10 | Apple Watch app | Won't (now) | — |
| — | Any social feature | **Won't (ever)** | — |

## 3.5 Release plan

- **R1 (MVP):** one full weekly loop works end to end: plan arrives → sessions logged offline with rest timer → report delivered → next plan generated. Includes PR list.
- **R2:** charts, unit toggle, polish based on 2–4 weeks of real use (see Phase 6).

## 3.6 Constraints recorded

| ID | Constraint | Consequence |
|----|-----------|-------------|
| C1 | iOS builds and HealthKit need Xcode on macOS. | The athlete has a Mac; builds are local with Xcode. |
| C2 | The athlete uses free provisioning (no paid Apple Developer membership), so installed apps expire every 7 days. | The app is re-installed from Xcode at least weekly. HealthKit works under free provisioning (confirmed by the athlete, 2026-12-15). Whether local data survives a re-install with the same bundle ID will be tested on the first build (risk accepted). If it doesn't, the reports in the repo still hold every performed set (see QA1). |
| C3 | Single user, no server. | Auth = one fine-grained GitHub token scoped to one repo, stored in the iOS Keychain. |

## 3.7 Decision log

| Date | Decision | Outcome |
|------|----------|---------|
| 2026-12-15 | D1 channel | **A + B fallback**: the planner moves to a Claude Code routine on a private GitHub repo; the app also supports paste import and report export. |
| 2026-12-15 | D2 timing | **Accepted** as proposed. |
| 2026-12-15 | D3 health data | **Accepted**: sleep and body weight only. |
| 2026-12-15 | C1 build | Local Mac with Xcode. |
| 2026-12-15 | C2 signing | Free provisioning; weekly re-install accepted. |

| 2026-12-15 | DA8 | Confirmed: claude.ai cannot commit to GitHub directly, so a Claude Code routine is required for D1-A. |
| 2026-12-15 | Remaining checks | The athlete will try them first, during R1: the routine's weekly commit to the private repo, and local data surviving the weekly re-install. |
