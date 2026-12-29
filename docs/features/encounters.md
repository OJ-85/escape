# Encounters

People, things and trouble on the road by day. Look at them with `make run ARGS="--sandbox=encounters"` and `encounter pedlar` in the console.

Every few in-game hours, while the player walks in the open, one encounter that fits the region, the day and the hour is set up 25 to 34 metres ahead, outside the picture. It is cleared away once the player has left. What belongs to the region comes more often than what can happen anywhere, and nothing repeats within six days.

## Adding one

Add an object to a file in `content/encounters/`, and its text to `content/text/encounters.csv`. All fields are described in `content/encounters/_schema/schema.json`.

```json
{"id": "encounter.toll", "regions": ["millrace"], "min_day": 5, "once": false,
 "hint_key": "encounters.toll.hint", "speaker_key": "encounters.toll.name",
 "pieces": [
   {"prop": "sprite.world.barrier", "at": [0, 1], "size": [2.4, 0.6]},
   {"person": "npc.encounters.toll", "at": [0, 0], "turns": "enemy.scavenger"},
   {"enemy": "enemy.husk", "at": [0, 0], "count": 3, "group": "drawn", "arrives": true}]}
```

- A **piece** is one of `prop`, `person`, `enemy`, `item`, or `dialogue` for something to look into. `at` is in metres from the middle. The whole is turned by quarter turns to fit the ground.
- A `prop` with a `size` in metres is solid. `EncounterWays` takes the ground under it out of the walkable area, so infected and people walk around it, and gives it back afterwards.
- Pieces with a `group` wait for the effect `encounter_release`. With `arrives` they come from out of sight.
- **People** are defined in `content/npcs/encounters.json`. Their conversation, and that of a thing, needs the condition `encounter`, so that it is over when the encounter is.
- Conversations use everything in [dialogue.md](dialogue.md), and:

| Condition | Met when |
| --- | --- |
| `encounter` | that encounter stands and is not settled |
| `encounter_clear` | nothing hostile that came with it still fights |
| `encounter_roll` | the number drawn for this encounter, 0 to 1, is between `min` and `max` |

| Effect | Does |
| --- | --- |
| `encounter_release` | brings in a `group` |
| `encounter_turn` | everybody with `turns` attacks |
| `encounter_noise` | makes a noise there, which draws the infected |
| `encounter_end` | settles it: nobody has more to say. Every answer that decides something needs it. |

## Why it cannot get stuck

Nothing waits for an encounter. It settles when an answer says so, when everybody is dead, or after `minutes`, and then goes as soon as the player is `clear_m` away. An unsettled one goes at `leave_m`. A quest must therefore never depend on one.

It is not saved. After loading a game those people have moved on, while things on the ground stay. What the player has met, and when the next one is due, is saved in the section `encounters`.

## Parts and tuning

`EncounterDirector` decides and watches, `EncounterPicker` chooses, `EncounterGround` finds room, `EncounterStage` is the one that stands in the world. Numbers are in `content/tuning/encounters.json`.

## Checks

`tests/unit/encounters/` plays 30 runs of 40 days and expects every encounter in them, and looks for room in every region. `tests/scenario/encounters/` sets each one up, takes every answer and checks that nothing is left behind.
