# Phase 6 — Evolution: Managing Changes

> Purpose: after deployment, assess the app's impact on stakeholder goals, check that the
> domain assumptions still hold, and manage requirement changes.
> Status: plan for after release R1.

## 6.1 Monitoring goals and assumptions

Every report in `reports/` is itself monitoring data, so no telemetry is needed.

| Monitored | How | Signal of a problem |
|-----------|-----|---------------------|
| G1 / E1 plan delivered | A `plans/<w>.json` commit exists before Monday 05:15 | Missing file or a rejected plan (R2 error shown) |
| G3 report delivered | A `reports/<w>.json` commit exists before the next planner run | Plan `coachNotes` say the report was missing (E3) |
| G2 logging coverage | Performed sessions per week vs. planned sessions | Repeatedly fewer sessions logged than the athlete remembers doing |
| E2 stable IDs | New `exerciseId`s per plan whose `name` matches an existing exercise | Any occurrence → see QA2 |
| DA6 health data | `healthDataStatus` and number of nights with sleep | `noData` for two weeks in a row |
| OQ1 routine commits | The first plan commit by the Claude Code routine in week 1 | No commit, so switch to fallback B and revisit D1 |
| OQ5 data survives re-install | Session history is still present after the first weekly re-install from Xcode | History gone, so revisit C2 (paid membership) or QA1 (restore from reports) |
| G0 progress | Estimated 1RM trend per main lift over 4–8 weeks | Flat or declining trend is input for the planner, not an app defect |

**Review cadence:** after 2 and 6 weeks of real use, run a short Exploration/Decision wave
on these signals and on open items QA1–QA3.

## 6.2 Change process

1. Record the change request (GitHub issue) with the goal it serves.
2. Use the traceability matrix (Phase 5 §5.4) to find the affected goals, requirements, scenarios and contract fields.
3. Update the documents in this folder in the same pull request as the code. Requirement IDs are never reused; a removed requirement is marked *withdrawn*.
4. Re-run the affected acceptance scenarios.

## 6.3 Contract versioning (plan/report JSON)

- **Additive, optional fields** → same `schemaVersion`. Readers must ignore unknown fields.
- **Renamed, removed or re-typed fields, or a meaning change** → `schemaVersion + 1`.
- During a version transition, the app accepts versions *n* and *n−1* for plans, and writes only version *n* reports.
- The planner prompt and the app's validator are updated together. The prompt embeds the current schema and an example.

## 6.4 Anticipated changes

| Change | Trigger | Impact |
|--------|---------|--------|
| Add HR/HRV/active energy to report | Planner needs recovery signals | D3 revisited; R14, report schema (additive) |
| Apple Watch logging | Phone in pocket is inconvenient | New actor in context diagram; G5 refinement |
| Switch channel to B or C | Routine limitations or cost | D1 revisited; R1, R16, E1–E3 |
| Token rotation | Fine-grained tokens expire | Settings screen to replace the token (R22) |
