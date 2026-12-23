# Phase 5 — Quality Assurance: Checking the Requirements

> Purpose: check the formulated requirements for completeness, relevance, clarity and
> testability, and their robustness against obstacles, before implementation.
> Techniques used: requirements review (checklist), goal-oriented analysis (obstacles),
> context-diagram consistency checks, and traceability.

## 5.1 Review checklist (first pass, 2026-12-15)

| Check | Result | Notes / action |
|-------|--------|----------------|
| Each requirement refers to shared phenomena only | Pass | E1–E3 are deliberately *expectations* on Claude, not machine requirements. |
| Each requirement is testable | Partial | Corrected 2026-12-23: R6, R11–R14, R17, R18, R20, R22 and R23 have no scenario in §4.5; R3 (sharing), R5 and R8 are only partly covered. R14/R19 need unit tests with fixed sample data. |
| Ambiguous terms defined | Partial | "Week" depends on DA9 (to confirm). "Current week" for an athlete who travels across time zones is undefined (see OQ2). |
| No conflicting requirements | Pass | R12 (Sunday reminder) vs. DA2/D2 (planner Monday 05:00) are consistent. |
| Realisable (no reference to future, bounded) | Pass with note | R16 "eventually committed" is unbounded; it is bounded in practice by DA7 and checked by the planner via E3. |
| Each goal refined to requirements + assumptions | Pass | See §5.4. |

## 5.2 Context diagram consistency (Letier §16.3)

- **Completeness:** every phenomenon used in R1–R23 appears among the inputs/outputs in Phase 4 §4.3. → Pass.
- **Relevance:** every input/output in §4.3 is referenced by at least one requirement or scenario. → Pass. (`token` → R22; `planPasted` → R3; `sessionStarted`/`sessionFinished` → report `startedAt`/`endedAt`; `appForegrounded`/`backgroundRefresh` → R1, R16.)
- The first pass failed completeness: R6, R18 and the R1/R16 triggers were missing from §4.3. Fixed by adding those inputs.

## 5.3 Obstacle analysis

An obstacle is a condition that prevents a goal, requirement or assumption from holding.
For each one, we choose a resolution.

| ID | Obstacle | Obstructs | Likelihood | Resolution |
|----|----------|-----------|------------|------------|
| O1 | Planner routine fails or produces no plan | E1 → G1 | Medium | Fallback B: paste plan from chat (R3); app keeps showing last plan |
| O2 | Plan is invalid JSON or violates the schema | E1 → G1 | Medium | R2 rejects it with a clear error; the prompt includes the schema and an example |
| O3 | Planner renames an exercise ID | E2 → G6 | Medium | Prompt instructs reuse. **New:** consider an app-side alias map (R2 candidate, deferred). |
| O4 | Athlete forgets the check-in | R12 → G3 | Medium | R12 reminder; R18 late submission; E3 tells the planner to note the missing report |
| O5 | Report not uploaded before Monday 05:00 (phone offline) | DA7 → G3 | Low | R16 retry; R17 manual export; E3 |
| O6 | iOS kills app or delays background refresh | R1, R16 | High | Do not rely on background work: also sync on every foreground. Background is best effort only. |
| O7 | HealthKit access denied or no samples | DA6 → G3 | Low | R15 sends the report anyway with a status |
| O8 | Local notification permission denied | R10 → G5 | Low | In-app countdown still visible. **New:** show a banner explaining the timer won't alert (R10a candidate). |
| O9 | Token leaked or repo made public | DA10 → G7 | Low | R22; fine-grained token limited to one repo with contents read/write; rotation documented (Phase 6) |
| O10 | Data loss when phone is lost or replaced | G2, G6 | Low | Reports in the repo hold all performed sets. **Gap:** local history isn't restorable from reports. Decide in the next cycle. |
| O11 | Planner and app disagree on schema version | E1, R2 | Low after launch | Versioning policy (Phase 6 §6.3) |

## 5.4 Traceability matrix

| Goal | Requirements | Expectations / assumptions | Acceptance scenarios |
|------|-------------|---------------------------|----------------------|
| G1 | R1, R2, R3, R4 | E1, DA7 | Plan intake (both), Paste plan (all), Week view (both) |
| G2 | R5, R6, R7, R8, Q1, Q2 | DA3 | Offline logging |
| G3 | R12, R13, R14, R15, R16, R17, R18 | DA6, DA7 | Weekly report (both) |
| G4 | (via G3) | E3 | — (world-side; checked in Phase 6) |
| G5 | R8, R9, R10, R11, Q3, Q4 | DA5 | Rest timer; Q4 by accessibility audit (Xcode Accessibility Inspector) |
| G6 | R19, R20 | E2 | Personal records |
| G7 | R22, R23 | DA10 | — (unit test: export contains no token) |

## 5.5 Defects found and open questions

| ID | Item | Severity | Owner |
|----|------|----------|-------|
| QA1 | O10: no restore of local history on a new phone | Medium | Decide in the next Decision wave |
| QA2 | O3: no protection against exercise ID drift | Medium | Candidate requirement: alias map |
| QA3 | O8: silent timer when notifications are denied | Low | Candidate requirement R10a |
| OQ1 | D1 agreed (A + B); DA8 confirmed. The routine's weekly commit to the private repo is to be tried in R1; fallback B covers a failure. | Accepted risk | Athlete |
| OQ4 | HealthKit under free provisioning: confirmed working | Closed | — |
| OQ5 | Local data surviving the weekly re-install: to be tried on the first build | Accepted risk | Athlete |
| OQ2 | Time-zone handling for "current week" while travelling | Low | Athlete |
| OQ3 | kg vs lb | Low | Athlete |
| OQ6 | R15 and its scenario expect `denied`, but HealthKit does not tell an app that read access was refused: it looks like no data. Decide before iteration 5. | High | Athlete |
| OQ7 | R12 asks for the check-in from Sunday 18:00, but R18 only allows a report for a closed week, and D2 closes the week on Sunday 23:59. Decide before iteration 5. | High | Athlete |
| OQ8 | R5 pre-fills reps, but the plan gives a range. Decided 2026-12-23: a set logged as planned saves the range itself (6–8); see R5. | Closed | — |
| OQ9 | The "HealthKit access denied" scenario expects the report to be *committed*. It belongs to iteration 5, and committing arrives in iteration 6. | Medium | Athlete |
| OQ10 | The LTL rest-alert property allows an alert before the rest ends and ignores the ±15 s of R11. | Low | Athlete |
| OQ11 | This repository is public. The exchange repository (DA10) must be a separate, private one, created before iteration 6. | High | Athlete |
| OQ12 | R19 does not say whether the first logged set of an exercise is a PR, or what "most reps at any load" compares. Decide before iteration 4. | Medium | Athlete |
| OQ13 | Plan rules beyond §4.4 (at least one session, exercise and set; no past week). Approved 2026-12-23 and added to §4.4. | Closed | — |
| OQ14 | A saved range (OQ8) has no single rep count, but the report contract has one `reps` number, and R19 needs one for estimated 1RM and most reps. Decide before iteration 4 (records) and iteration 5 (report). | High | Athlete |

**Verdict:** the requirements are good enough to start R1 implementation. OQ1 and OQ5 are accepted
risks, to be confirmed in the first week of real use.
