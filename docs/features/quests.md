# Quests

Quests are data. `QuestLog.current(tree)` runs them, keeps the story flags and saves both.

## Writing a quest

Add `content/quests/<folder>/<name>.json`, its text to your CSV, and run `python3 tools/validate/check_quests.py`.

```json
{
  "id": "quest.act1.water", "title_key": "act1.water.title", "summary_key": "act1.water.summary",
  "faction": "faction.holdouts",
  "requires": [{"if": "standing", "faction": "faction.holdouts", "at_least": "neutral"}],
  "limit_hours": 48,
  "on_complete": [{"do": "reputation", "faction": "faction.holdouts", "amount": 10}],
  "stages": [
    {"id": "find", "objectives": [
      {"id": "bottles", "type": "collect", "item": "item.water_bottle", "count": 3, "text_key": "act1.water.find"}]},
    {"id": "bring", "objectives": [
      {"id": "give", "type": "deliver", "item": "item.water_bottle", "count": 3, "npc": "npc.osei", "text_key": "act1.water.bring"}]}
  ]
}
```

- **Starting:** the effect `start_quest`, usually in a conversation, or `"auto_start": true` as soon as `requires` is met.
- **Stages** run in order. `next` branches: the first way whose `when` is met is taken, and `"to": "end"` finishes the quest.
- **Objectives** of a stage are all needed, or one of them with `"need": "any"`. An `optional` one never holds the stage. Their IDs must be unique in the quest.
- **`at`** says where an objective is done, for the paper map: a location, `home` for the player's hideouts, or `anywhere` when there is nothing to point at. Every objective the player reads needs it, unless it has a `location`. `check_worldmap.py` tells when it is missing or wrong.
- **`places`** puts an objective in one of several places, so that runs differ. It is a list, and each entry holds the `type`, `text_key`, `at` and other fields that belong to that place; `id`, `count` and `on_done` stay outside. The run's seed picks one, so nothing is saved, and the condition `placed` lets people talk about it before the quest begins. Say nothing about the place in the title, the summary or a later stage.
- **Effects** go in `on_start`, `on_complete`, `on_fail`, and in `on_done` of a stage or an objective.
- **Failing:** `limit_hours`, `fail_when` or the effect `fail_quest`.
- **Repeating:** `repeat_after_hours` makes it available again that long after it ended.
- **`hidden`** quests show no messages. Use them for things that happen behind the scenes.

### Objective types

| Type | Fields | Done when the player |
| --- | --- | --- |
| `collect` | `item` | carries `count` of it |
| `deliver` | `item`, `npc` | has spoken with them while carrying `count`, which is then handed over |
| `talk` | `npc` | has spoken with them |
| `reach` | `place` and `radius_m`, or `location` | is there |
| `interact` | `place` | uses the place |
| `kill` | `enemy` or `npc` or neither, `by` | kills `count` infected of that kind, that person, or any infected. `"by": "anyone"` counts every death. |
| `survive` | `fell_flag` | sees `count` dawns. With `fell_flag`, the first dawn after a death sets that flag instead of counting. |
| `craft`, `use` | `item` | makes or uses `count` |
| `claim` | `hideout` | claims it, or any hideout |
| `meet` | `when` | the conditions are true. For flags, reputation and everything else. |

### Conditions

`{"if": "flag", "flag": "wren.answered"}`. Add `"not": true` to turn one round. A list means all of them.

| `if` | Fields |
| --- | --- |
| `flag` | `flag` |
| `quest` | `quest`, `state`: `locked`, `available`, `active`, `completed`, `failed` |
| `stage`, `objective` | `quest`, and the stage it is in or the objective that is done |
| `placed` | `quest`, `objective`, `at`: where this run has an objective with `places` |
| `reputation`, `standing` | `faction`, and `min`, `max` or `at_least` |
| `item` | `item`, `count` |
| `day`, `viral_load` | `min`, `max` |
| `phase` | `phase`: `dawn`, `day`, `dusk`, `night` |
| `place_stands` | `location`: whether it is part of this run. A run shows only some places of a region, so a quest that needs one of those asks for it in `requires`. |
| `any` | `of`: a list of conditions, one of which must be true |

### Effects

`{"do": "give_item", "item": "item.tape", "count": 2}`

| `do` | Fields |
| --- | --- |
| `set_flag` | `flag`, `value` (true if left out) |
| `start_quest`, `fail_quest` | `quest` |
| `finish_objective` | `quest`, `objective` of its current stage |
| `reputation` | `faction`, `amount` |
| `give_item`, `take_item` | `item`, `count`. What does not fit falls at the player's feet. |
| `viral_load` | `amount` |
| `pass_time` | `minutes` |
| `toast` | `text_key` |
| `ending` | `ending` |

## Places

A place is a legend entry of a map, `M marker id=millrace.pump use=act1.pump.start hold=2`. `use` is the text key of the prompt and `hold` the seconds, both only for places that an `interact` objective uses. Such a place reacts only while an objective waits for it. In a scene without a map, put `game/quests/places/story_place.tscn` instead. `StorySpot.find(tree, id)` finds either, even in a part of the map that is not loaded.

## Adding your own words

A feature adds a condition, an effect or an objective type with a file in `content/extensions/story_conditions/`, `story_effects/` or `quest_objectives/`:

```json
{"entries": [{"id": "has_perk", "script": "res://game/progression/perk_rules.gd", "params": {"fields": {"perk": "ref:perks"}}}]}
```

The script extends `StoryRule` or `QuestObjective`. `fields` tells the check what may be written: `ref:<kind>`, `text`, `flag`, `place`, `location`, `string`, `number`, `boolean`, `conditions`, `stage`, `objective` or `one_of:a|b`. A `?` at the end makes a field optional.

## What the check finds

Unknown IDs, words, fields, places and text keys, stages that are never reached or never end, quests that nothing starts, and flags that are read but never set. A flag set or a quest started from code counts when its full name stands in a script.

## For other features

- `quests.start(id)`, `fail(id)`, `finish_objective(id, objective)`, `state_of(id)`, `set_flag(flag)`, `has_flag(flag)`.
- `Events.progress` announces `quest_changed` and `objective_changed`. `StoryEvents.bus()` has flags, stages, places and conversations.
- State that a quest looks at is read several times a second, so there is nothing to notify.

## Journal and tracker

`J` or the pause menu opens the journal: quests to do and quests that ended, plus what each faction thinks of the player and what was heard on the radio. Choosing a quest follows it. The followed quest's objectives show in the corner when they change; the setting `setting.interface.quest_tracker` keeps them there or hides them.

## Samples and sandbox

`content/quests/samples/jobs.json` has one quest for each objective type, all given by Mae in `game/quests/sandbox/quests.tscn`. `tests/scenario/quests/` has a bot finish all of them. The bench and the gatehouse there are stand-ins that only announce a craft and a claim, until crafting and hideouts exist.

A kill also counts when the target bleeds to death from the player's wound.

## Tuning and debug

`content/tuning/quests.json`: how often quests look at the world, the usual size of a place, and how long the tracker stays.

`quest` lists all quests. `quest start|finish|fail|track <quest>` changes one, where `finish` completes the current stage. `flag <flag> [off]` sets a flag. `quest_place <number>` puts every objective with `places` into that one of them, and `quest_place run` gives them back to the run.
