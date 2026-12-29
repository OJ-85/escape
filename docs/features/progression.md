# Progression

Experience, the three skill trees and their perks. Try it with `make run ARGS="--sandbox=progression"`; the skills are a page of the pause menu.

## Parts

| Part | What it is |
| --- | --- |
| `ProgressionSystem` | One per world: experience, levels and perks. Saved as the section `progression`. |
| `SkillSources` | Turns fights, searches, crafts and blueprints into experience |
| `PerkDef` | A perk from `content/perks/` |
| `SkillBody` | On the player. Carries out what perks do. |
| `RunRules` | A service that puts factors on tuning values, from perks and from everything else that scales the game |
| `SkillsPage` | The page of the pause menu |

## Experience

`Events.progress.experience_gained(tree, amount)` is a request to add experience. Anyone may emit it, with the trees `agility`, `force` and `wits`. At night it counts double, so do not add a bonus of your own.

| Tree | From |
| --- | --- |
| Agility | traversal moves, announced by the traversal feature |
| Force | damage dealt to infected and fighting humans, and their maximum health when they die by the player's hand |
| Wits | the first search of a container, everything crafted, blueprints read. Stealth has to announce its own. |

Each tree has 10 levels. `Events.progress.skill_level_reached` reports each one.

## Perks

A level can hold two perks, and the player learns one of them, for good and whenever they like. There are 12 so far, at levels 1 and 4. Levels without perks only count toward the next ones.

```json
{"id": "perk.thick_skin", "tree": "force", "level": 1, "name_key": "...", "desc_key": "...", "effects": {"damage_taken": 0.88}}
{"id": "perk.steady_hands", "tree": "wits", "level": 1, "name_key": "...", "desc_key": "...", "tuning": {"loot.lock.zone": 1.35}}
```

- **`tuning`** needs no code: a factor for any number in `content/tuning/`, as `<feature>.<key>`. It works only for numbers that are read with `number()` when they are used, and it applies to everybody who reads them, enemies included.
- **`effects`** are for the player alone. The schema lists them. A new one is added to the schema and to `skill_body.gd`, and to `PerkDef.FACTORS` if it multiplies.
- Always write perks in pairs. A unit test checks this and the names in `tuning`.

## For other features

```gdscript
var skills: ProgressionSystem = ProgressionSystem.current(get_tree())
skills.level_of(&"wits")
skills.has_perk(&"perk.steady_hands")
skills.effect(&"stamina_cost")
RunRules.current().set_factors(&"my_feature", {"loot.abundance": 1.2})   # {} takes them back
```

Conversations and quests have the conditions `{"if": "skill", "tree": "wits", "min": 3}` and `{"if": "perk", "perk": "perk.long_jump"}`, and the effect `{"do": "experience", "tree": "wits", "amount": 40}`, which the night does not double.

## Tuning

`content/tuning/progression.json`, group `experience`: `level_costs` is what each level costs after the one before, `night_factor` the bonus of the night, and `force` and `wits` say what each deed is worth. Agility amounts are in `content/tuning/traversal.json`.

## Debug

`skills` shows everything, `skill <tree> <level>` raises a tree and `perk <perk>` takes a perk with the levels it needs.
