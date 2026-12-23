# Requirements Engineering — Fitness App

Requirements for an iPhone training log (Hevy-like, **no social features**) that
receives a weekly training plan from Claude and sends back a weekly training/health report.

For the one-page summary of where the product is going, read [00-destination.md](00-destination.md).

## Method

We follow Emmanuel Letier, *Requirements Engineering — A Concise Guide to Modern Ideas
and Practices* (online draft, <http://www0.cs.ucl.ac.uk/staff/E.Letier/book/>), which
organises the process into **six phases** traversed in waves, not strictly in sequence:

| # | Phase | Purpose (Letier, ch. 8) | Document | Status |
|---|-------|-------------------------|----------|--------|
| 1 | Initiation | Scope the problem: goals, scope, stakeholders | [01-initiation.md](01-initiation.md) | Draft |
| 2 | Exploration | Understand the world-as-is, generate ideas for the world-to-be | [02-exploration.md](02-exploration.md) | Draft |
| 3 | Decision | Scope the solution: choose ideas, prioritise, plan releases | [03-decision.md](03-decision.md) | Agreed 2026-12-15 |
| 4 | Formulation | Detailed, testable requirements | [04-formulation.md](04-formulation.md) | Draft |
| 5 | Quality Assurance | Check completeness, relevance, clarity, testability | [05-quality-assurance.md](05-quality-assurance.md) | Draft |
| 6 | Evolution | Monitor goals/assumptions after release, manage change | [06-evolution.md](06-evolution.md) | Plan only |

```mermaid
flowchart LR
  I[1 Initiation] --> E[2 Exploration] --> D[3 Decision] --> F[4 Formulation] --> Q[5 Quality Assurance] --> V[6 Evolution]
  V -. new cycle .-> E
  D -. gaps .-> E
  Q -. defects .-> F
```

### Vocabulary (Letier, ch. 2–3)

- **World** — the part of reality affected by the app (the athlete, the gym, Claude, Apple Health, GitHub).
- **Machine** — what we build: the iPhone app.
- **Domain goal (G)** — desired property of the world; may need several actors. Written with *must/should*.
- **Machine requirement (R)** — desired property of the machine at its interface with the world; refers to shared phenomena only; satisfied by the machine alone.
- **Domain assumption (DA)** — property of the world we rely on (law of nature or expected behaviour of another actor).
- **Planner expectation (E)** — a domain assumption on the Claude planner's behaviour. It is numbered separately because we control it through the planner's prompt, so it is changed together with the app.
- **Correctness** — `Req, Dom ⊢ Goals`: requirements plus valid assumptions entail the goals.

### Notes on the source

The book is a work in progress. Chapters 1–8 and the Part III chapters on context diagrams,
conceptual models and scenarios are available; the per-phase chapters (9–14), goal models
(19), specification by example (20) and formal specification (21) are not yet published.
Where those are missing we use the notations the book itself defers to: KAOS-style goal
refinement (van Lamsweerde 2009, which the six-phase model builds on), Given-When-Then
scenarios, and Linear Temporal Logic.

Diagrams are Mermaid so they render on GitHub. Mermaid has no pictograms, so actors in
context diagrams use the "traditional" notation the book allows: boxes for systems, rounded
boxes for people, the machine in bold blue, and a dashed frame for the work boundary.
