# Progression

Experience, the three skill trees and their perks, what death costs, and the difficulty of a run.

Sandboxes, opened with `make run ARGS="--sandbox=<name>"`: `progression/progression` (the skills are a page of the pause menu), `progression/two_hideouts` (sleep, then `die` and `wake`) and `progression/death` (the backpack left behind).

## Parts

| Part | What it is |
| --- | --- |
| `ProgressionSystem` | One per world: experience, levels and perks. Saved as the section `progression`. |
| `SkillSources` | Turns fights, searches, crafts and blueprints into experience |
| `PerkDef` | A perk from `content/perks/` |
| `SkillBody`, `SkillBlows` | On the player. Carry out what perks do. |
| `RunRules` | A service that puts factors on tuning values, from perks and from everything else that scales the game |
| `SkillsPage` | The page of the pause menu |
| `DeathSystem` | One per world: where the player wakes and where the backpack lies. Saved as the section `death`. |
| `DeathPrice` | What a death costs besides the backpack |
| `LostBackpack` | The backpack on the ground |
| `DeathScreen` | The screen after a death. Replaces the plain one of the flow feature. |
| `RunMode` | A service with the difficulty of the run. Saved as the section `run_mode`. |
| `ModeOptions` | The choice of difficulty and clock below the slots of a new game |

## Experience

`Events.progress.experience_gained(tree, amount)` is a request to add experience. Anyone may emit it, with the trees `agility`, `force` and `wits`. At night it counts double, so do not add a bonus of your own.

| Tree | From |
| --- | --- |
| Agility | traversal moves, announced by the traversal feature |
| Force | damage dealt to infected and fighting humans, and their maximum health when they die by the player's hand |
| Wits | the first search of a container, blueprints read, and everything crafted: by the value of what was made, more the first time, and without the bonus of the night. Stealth has to announce its own. |

Each tree has 10 levels. `Events.progress.skill_level_reached` reports each one.

## Perks

A level can hold two perks, and the player learns one of them, for good and whenever they like. There are 60, one pair at every level of every tree. `tests/unit/arsenal/test_arsenal_perks.gd` tests each of them, and fails for a new one without a test.

```json
{"id": "perk.thick_skin", "tree": "force", "level": 1, "name_key": "...", "desc_key": "...", "effects": {"damage_taken": 0.88}}
{"id": "perk.steady_hands", "tree": "wits", "level": 1, "name_key": "...", "desc_key": "...", "tuning": {"loot.lock.zone": 1.35}}
```

- **`tuning`** needs no code: a factor for any number in `content/tuning/`, as `<feature>.<key>`. It works only for numbers that are read with `number()` when they are used, and it applies to everybody who reads them, enemies included.
- **`effects`** are for the player alone. The schema lists them. A new one is added to the schema and carried out where it belongs (`salvage` by crafting, `light_air` by `ViralBreath`), usually in `skill_body.gd` (`skill_blows.gd` for the player's own blows), and to `PerkDef.FACTORS` if it multiplies. Others can add to them through `SkillBody.extra_sources`.
- Always write perks in pairs. A unit test checks this and the names in `tuning`.

## Death

1. The player dies. Nothing is saved while they are dead.
2. *Wake up* moves the clock to the next dawn. The night ends as it would have, with all that hangs on it.
3. They wake where they last lay down, or where the run began if they never did, with three quarters of their health. If that is in another region, the run is saved and opened again there. If the save cannot be written, it is opened from memory.
4. Everything in the backpack that can be dropped stays where they last had firm ground. The hotbar, what is worn and story items are kept, but weapons on the hotbar lose 15% of their condition, though never below 40% (`weapon_floor`). A note on the paper map marks the place.
5. Using the backpack takes back what fits. A second death removes the first backpack, even if nothing new is left behind.

**The night after** a death has half the budget (`night_relief`), because somebody without a backpack and with worn weapons would lose it too, and the next one. A Viral Load above 60 falls to 60.

**A home that falls** costs more. If the player dies at home at night, or while an attack goes on, `DeathPrice` takes 25 to 40% of the food, medicine and fuel in the stash, breaks one lamp or springs one trap, and adds 8 Viral Load, though never as far as Turning. Broken boards stay broken. The screen says so before the player wakes.

**Leaving on the death screen:** nothing is saved, so the death can be undone, and *Load the last save* offers that openly. A mode with `keeps_death` (Harsh) writes the death into the autosave and the manual save at once. Such a save wakes the player as soon as it is opened. Weekly saves are left alone.

Infected sent by the night are removed near the bed, and all others forget the player. `Events.player.respawned` reports the waking.

## Difficulty

| Mode | What it changes |
| --- | --- |
| Story | less damage, more loot, smaller nights, and a death costs only the backpack |
| Standard | 20% less damage than the enemy files say, which are the numbers for a fight without any help, and nights that grow by a fifth less from day to day |
| Harsh | rules of its own: no sleep from dusk to dawn, one more wave each night, most traders restock every 72 hours instead of 48, the strike can be delayed by 3 days at most, and a death cannot be undone. Also more damage (what the enemy files say), less loot and larger nights. Waking up after a death is as on Standard: with half the health and no lighter night, one death led to the next. |
| One Life | as Standard with less damage still, but the first death deletes the save, at once and not when the screen closes |

With the **open clock** the state is never burned: it switches off `cauterize.enabled` of the escape feature. Texts that speak of the deadline can ask with the condition `open_clock`.

A mode is an entry in `modes` of the tuning file. `tuning` holds factors for any tuning value, as perks have them. The numbers are held to bands for a whole run, see [balance.md](balance.md).

Anything else to choose before a new game goes in the slot `new_game_options`, a control below the slots.

## For other features

```gdscript
var skills: ProgressionSystem = ProgressionSystem.current(get_tree())
skills.level_of(&"wits")
skills.has_perk(&"perk.steady_hands")
skills.effect(&"stamina_cost")
RunRules.current().set_factors(&"my_feature", {"loot.abundance": 1.2})   # {} takes them back
```

Conversations and quests have the conditions `{"if": "skill", "tree": "wits", "min": 3}` and `{"if": "perk", "perk": "perk.long_jump"}`, and the effect `{"do": "experience", "tree": "wits", "amount": 40}`, which the night does not double. For the run there are `{"if": "mode", "mode": "harsh"}` and `{"if": "open_clock"}`.

## Tuning

`content/tuning/progression.json`, group `experience`: `level_costs` is what each level costs after the one before, `night_factor` the bonus of the night, and `force` and `wits` say what each deed is worth. Agility amounts are in `content/tuning/traversal.json`. The group `death` has what a death costs and the radius cleared around the bed, `modes` the difficulties.

## Debug

`skills` shows everything, `skill <tree> <level>` raises a tree and `perk <perk>` takes a perk with the levels it needs. `die` and `wake` go through a death without its screen, and `mode <mode>` changes the difficulty.
