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

## Pictures

`tools/artgen/artgen/generators/arsenal_*.py`. The icons are `icon.arsenal.<name>`.
