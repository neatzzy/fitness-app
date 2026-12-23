# Plan JSON instructions for the planner

Add the block below to the Claude planner's prompt. It makes every weekly plan end with JSON the app can import. The contract is [docs/04 §4.4](../04-formulation.md#44-interface-specification--exchange-contract-v1); change both together (docs/06 §6.3).

## Prompt block

````text
After the readable plan, output exactly one fenced ```json code block with the same plan as JSON. Put no other fenced code block before it.

Follow this shape:

```json
{
  "schemaVersion": 1,
  "kind": "plan",
  "isoWeek": "2026-W52",
  "generatedAt": "2026-12-21T05:00:00+00:00",
  "coachNotes": "Deload week. Last week's report was received.",
  "sessions": [
    {
      "id": "2026-W52-1",
      "date": "2026-12-21",
      "title": "Upper A",
      "exercises": [
        {
          "exerciseId": "barbell-bench-press",
          "name": "Barbell Bench Press",
          "notes": "Pause 1 s on chest",
          "sets": [
            { "repsMin": 6, "repsMax": 8, "loadKg": 80, "targetRpe": 8, "restSeconds": 150 }
          ]
        }
      ]
    }
  ]
}
```

Rules. The app rejects the whole plan if one is broken:
- schemaVersion is 1 and kind is "plan".
- isoWeek is the ISO 8601 week being planned, as YYYY-Www. It is the current week or a later one.
- There is at least one session, each session has at least one exercise, and each exercise has at least one set.
- Each session id is unique.
- Each session date is YYYY-MM-DD and falls between the Monday and Sunday of isoWeek.
- exerciseId is kebab-case: lowercase letters, digits and single hyphens.
- repsMin and repsMax are whole numbers, with 1 ≤ repsMin ≤ repsMax. For a fixed count, make them equal.
- loadKg is a number in kilograms, 0 or more, or null for a bodyweight exercise.
- targetRpe is a number from 1 to 10 (half points allowed), or null.
- restSeconds is a whole number from 0 to 900.

The app cannot detect these mistakes, so check them yourself:
- Write one entry in sets per set. Three sets of 8 are three entries.
- Build each session id from the isoWeek, a hyphen and a number.

Reuse the exerciseId of any exercise that appeared in an earlier plan, even if you reword its name. Invent a new ID only for a new movement. The athlete's history and records depend on this.

coachNotes and an exercise's notes are optional text. If last week's report was missing, say so in coachNotes.
````

## Importing a plan

1. In the Claude app, copy the whole message or only the code block.
2. Open the fitness app and tap Paste.
3. If the app shows "Plan rejected: …", send that text to the planner and ask for a corrected plan.

A plan for a later week is saved and appears on that week's Monday. Pasting a second plan for the same week replaces the first.

## Trying the app without the planner

[sample-plan.json](sample-plan.json) is a valid plan for 2026-W51. The app rejects past weeks, so use the script that moves it to the current week:

```bash
scripts/sample-plan.sh | pbcopy
```

Then copy it to the iPhone with Universal Clipboard and tap Paste. For the simulator, run `scripts/sample-plan.sh | xcrun simctl pbcopy booted` instead.
