# The full set

The weapons, mods, perks, mutations, gear and supplies of version 1.0. It is mostly data: the rules belong to the features named below.

## Melee weapons

24 weapons in four tiers of six. `tier` in `content/weapons/` is 1 for what lies around, 2 for proper tools, 3 for heavy work and 4 for the best. The later 19 have no moveset of their own. They are `like` one, with factors:

```json
{"id": "weapon.boar_spear", "kind": "melee", "tier": 3, "durability": 140, "repair": {"item.wood": 3},
 "moves": {"like": "pipe", "type": "pierce", "damage": 1.35, "seconds": 1.1, "reach": 1.5, "arc": 0.35}}
```

`seconds` changes the wind-up and the recovery. The factors leave the shove alone. In code, `MeleeMoveset.shape` holds those of the weapon, and `MeleeMoveset.extra` those of mods and perks.

A unit test holds the balance: each tier does more damage per second than the one before, and a husk takes two to five light blows, three or four with tier 2.

## Mods

12 mods, four for guns only or as well. Besides the older factors a mod can have `stamina_scale`, `stagger_scale` and `magazine_scale`. A gun with a single round takes no larger magazine.

## Perks and mutations

60 perks, two for each of ten levels in three trees, and 9 mutations, three for each state. The 48 and 6 of this feature are in `content/perks/arsenal.json` and `content/mutations/`. How they work is in [progression.md](progression.md) and [viral.md](viral.md).

## Gear

15 tools: torch, lockpick, grapple line, respirator, padded jacket, and ten of this feature in `content/items/arsenal_gear.json`. Fittings of the hideout are not counted. An item that is worn can have:

- **`worn_effects`**: the same names and rules as the `effects` of perks.
- **`worn_tuning`**: factors on tuning values, as in the `tuning` of perks.
- **`lamp`**, for the light slot: factors on the player's torch, `uv`, `color`, `seconds` of charge, and the `battery` item that fills it again. Without a lamp the player has no light. The `torch` action puts on one from the backpack.

`ArsenalEffects`, on the player, adds them up and hands them to `SkillBody` and `RunRules`. A lamp keeps its charge in the state of its stack. One with a `battery` uses up a carried one when it runs dry. One without fills up while it is off (`lamp.refill_per_second`).

## Supplies

20 consumables, blueprints not counted. One that works for a while is an entry of `buffs` in `content/tuning/arsenal.json`, with `effects` and `tuning` like a perk, and an entry of the `item_effects` slot with the script `arsenal_buff_effect.gd`. The `amount` on the item is how many seconds it lasts. A second dose is refused until half of the first is over. The HUD lists what is at work, and a save keeps it.

## Recipes and finds

70 recipes, which is what the plan calls blueprints. 16 of the 24 melee weapons and all 12 mods can be made. Five new items teach the better ones: bladesmith, heavy tools, gunsmith, field medicine and armour. All of it is in the shared loot tables or can be made, which a unit test checks. Most weapons share a roll with others through `or`, see [loot.md](loot.md).

Sandbox: `arsenal/arsenal`, a yard at night with all gear and supplies.

## Pictures

`tools/artgen/artgen/generators/arsenal_*.py`. The icons are `icon.arsenal.<name>`.
