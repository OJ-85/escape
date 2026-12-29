# Tutorial

Short hints that teach through play. One appears when it helps, says which button to press, and goes as soon as the player has done it. Nothing pauses the game or waits for an answer. Try it with `make run ARGS="--sandbox=tutorial"`.

The rest of the teaching is done by Act 1: Wren's radio talks and the order of the first quests.

## Rules

- A lesson has a **situation**. The hint shows only while that is true, after it has lasted for `wait_seconds`.
- Pressing one of its buttons in the situation ends the lesson for good, also before the hint has appeared. Somebody who knows the game sees almost nothing.
- A hint that was on screen for `give_up_seconds` in all does not come back.
- Only one shows at a time. The lowest `order` wins, so what keeps the player alive comes first.
- The setting `setting.interface.tutorial` turns all of it off. What is over is saved with the run.

## Adding a lesson

`content/extensions/tutorial_lessons/<feature>.json`, with the text in your CSV:

```json
{"entries": [{"id": "torch", "script": "res://game/tutorial/tutorial_lesson.gd", "order": 55,
  "params": {"text_key": "tutorial.torch", "situation": "is_dark", "actions": ["torch"], "wait_seconds": 1}}]}
```

| Param | Meaning |
| --- | --- |
| `situation` | a method of `TutorialSituations` that takes nothing and returns a bool |
| `actions` | the buttons to show. A gamepad shows only the first, because a stick covers four actions. |
| `goal` | a situation that ends the lesson, instead of a button |
| `after` | lessons that must be over first |
| `moment` | `calm` (the default): not while hunted or besieged. `hunted`: not in a siege. `any`: always, for what keeps the player alive. |
| `wait_seconds` | how long the situation must last |

Keep a hint to one line. A unit test checks the length, the situations, the actions and the texts.

## Parts

`TutorialSystem` picks the hint and remembers what is over. It is a play system, so sandboxes and screenshots of other features stay clean. `TutorialSituations` looks at the player, and `TutorialHint` draws.

## Tuning and debug

`content/tuning/tutorial.json`: distances and thresholds of the situations, and the timing. All numbers are first guesses.

`tutorial` lists the lessons. `tutorial reset`, `tutorial skip` and `tutorial finish <lesson>` change them.
