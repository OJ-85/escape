# Crafting

Making things by hand, at a workbench and on a stove. Recipes are data, work takes in-game time, and blueprints teach what is not common knowledge. Try it with `make run ARGS="--sandbox=crafting"`.

## Parts

| Part | What it is |
| --- | --- |
| `RecipeDef` | A recipe from `content/recipes/`. Adding one means adding a line to a JSON file. |
| `CraftingStation` | A queue, a tray and a tier: the player's hands, one workbench or one stove |
| `CraftingSystem` | One per world. Owns every station, moves their work along with the clock, and knows which blueprints were read. Saved as the section `crafting`. |

| `CraftingBench` | The workbench or stove that a map places. It only opens the screen of its station. |
| `CraftingLayer`, `CraftingScreen` | The screen, for the hands on `craft` (C) or for a bench. It pauses the game. |
| `CraftingPage` | Recipes, details and queue. Also a page of the pause menu, for gamepads. |
| `CraftingHud` | What the hands are making, above the hotbar |

## On a map

| Legend type | Keys |
| --- | --- |
| `workbench` | `tier`: what it starts with, 1 if left out. Two cells wide with the marker in the middle. |
| `stove` | none |

In a location with a hideout they work once it is claimed. Elsewhere anybody can use them, but without power and without upgrades. They block the way, but the walkable area does not know it, so put them against a wall.

A page for the workbench goes in the `workbench_panels` slot. Weapon repair is one.

## Rules

- **Materials** are taken when work is queued, from the backpack and the hotbar. Cancelling gives all of them back.
- **Time:** work follows the in-game clock, one minute to a real second, wherever the player is. It also goes on while they sleep.
- **By hand:** an attack or a hit interrupts the work for a few minutes. Losing blood does not. What is finished goes into the backpack, or to the ground when that is full.
- **At a workbench or stove,** finished things lie on its tray until somebody takes them.
- **A workbench** also does everything that can be done by hand. It has four tiers. The next tier costs materials, and only a workbench in a hideout can get one.
- **Power:** recipes of tier 3 and 4 draw power while they are worked on. Without a running generator the work waits.
- **Blueprints** are items. Reading one teaches all its recipes; a second copy is kept for barter.

## Recipe fields

| Field | Meaning |
| --- | --- |
| `item`, `count` | what it makes, and how many |
| `needs` | the materials, each `{"item": ..., "count": ...}`. Never weapons, because their condition would be lost. |
| `station` | `hand`, `workbench` or `stove` |
| `tier` | the workbench it needs, 1 to 4 |
| `minutes` | in-game minutes of work |
| `blueprint` | the item that teaches it. Everybody knows a recipe without one. |

What is made must be worth 1.2 to 1.8 times its materials, by the `value` of the items. `tools/validate/check_crafting.py` checks it. Traders pay half of the value, so more would turn scrap into medicine.

The content check, which is part of the unit tests, rejects unknown items and tiers. `tests/unit/crafting/test_recipes.gd` checks the rest.

A new blueprint is an item with the tag `blueprint` and the effect `learn_<name>` in `content/items/crafting.json`, and that effect in `content/extensions/item_effects/crafting.json`.

## For other features

```gdscript
var system: CraftingSystem = CraftingSystem.current(get_tree())
system.learn(&"item.blueprint_electrics")   # without the item, such as from a conversation
system.has_read(&"item.blueprint_electrics")
```

- `Events.items.crafted` reports everything made, with the player as the entity, also when a workbench finishes while they are away.
- **Loot and trade:** the blueprints are `item.blueprint_crossbow`, `_electrics`, `_reloading`, `_explosives` and `_suppressant`. No loot table holds them yet.

## Tuning

`content/tuning/crafting.json`

| Value | Meaning |
| --- | --- |
| `queue_length` | jobs in one queue |
| `hand.interrupt_minutes` | how long an attack or a hit stops work by hand |
| `bench.watts` | power that recipes of each tier draw |
| `bench.upgrades` | materials for tiers 2 to 4 |

## The stash

A station in a hideout also uses what lies in the stash there, after what the player carries. While its screen is open, `InventoryComponent.reach` is the stash. `at_hand` counts both and `spend` takes from both, so repairs and mods work the same way.

## Debug

`craft [workbench|stove]` opens the screen. `recipes`, `learn <blueprint|all>`, `materials <recipe>` and `bench <1-4>`.

## Known gaps

- During sleep the clock moves an hour at a time, so a generator that runs dry can still finish that hour's work.
- The numbers are first guesses, and nobody has played a run with them yet.
