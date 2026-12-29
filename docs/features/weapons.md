# Weapons

Wear, repair, mods, guns and throwables. Try it with `make run ARGS="--sandbox=weapons/range"`, and the workbench page with `weapons/bench`. Melee moves themselves are in [combat.md](combat.md).

## Parts

| Part | Job |
| --- | --- |
| `WeaponDef` | How a weapon wears and shoots, from `content/weapons/`. `weapon.pistol` belongs to `item.pistol`. |
| `WeaponModDef` | A mod, from `content/weapon_mods/`. `mod.uv_strip` is `item.uv_strip` while it is not fitted. |
| `WeaponStack` | One weapon as somebody owns it: `WeaponStack.of(item_stack)`. Wear, rounds and mods live in `ItemStack.state`, so they are saved with the item. |
| `WeaponHands` | The weapon in the player's hand, in the `player` slot. `WeaponHands.of(player)` |
| `WeaponShooter` | Fires a gun for any entity |
| `ThrowableDef` | What a throwable does, from `content/throwables/`. `throwable.bottle` belongs to `item.bottle`. |
| `WeaponFlight` | The way through the air. The aiming line and the object use the same one. |
| `WeaponThrown`, `WeaponZone` | The object in flight, and the fire, light or bangs it leaves |
| `WeaponHud` | Rounds and condition, bottom right |
| `WeaponBenchPanel` | Repairs weapons and changes mods, in the `workbench_panels` slot. It opens once a workbench screen shows that slot; until then only the sandbox does. |

## Rules

- **Wear:** each hit or shot costs one use of `durability`. Below half, damage falls slowly. A broken weapon hits weakly and a broken gun does not fire. Nothing is destroyed, so it can always be repaired.
- **Jams:** a gun in bad condition can jam. Reloading clears it, and the round is kept.
- **Repair** costs a share of the full price, by how worn the weapon is.
- **Mods:** two slots, never the same mod twice. Taking one off returns it, and with it the rounds that no longer fit.
- **Aiming:** hold `block` with a gun in the hand, then `attack_light` fires. The spread starts wide and settles. Moving and firing widen it. Without aiming, a gun is a club.
- **Reloading:** `reload`, or firing an empty gun. Firing, a stagger or changing the weapon interrupts it. The shotgun loads shell by shell.
- **Shots** arrive at once, on the shooter's own height level. Walls and closed doors stop them, low cover does not. A shot at a door damages it.
- **Noise** comes from `noise` of the gun, however quietly the shooter walks. Mods can change it.
- **Bolts** can often be picked up where they ended.

### Throwables

- **Throwing:** hold `block` with one in the hand, then `attack_light`. A mouse picks the place, a stick picks the distance by its tilt. The line shows where it lands, and the circle what it covers.
- **Height levels:** a throw is low and stops at walls. Aimed at a roof whose walls are in the way, it goes up in a higher arc. Aimed beside a roof, it goes down to the street. From below ground nothing leaves.
- **Bodies** in the way are hit while it flies lower than a person, so a long throw passes over the first heads. Glass breaks without stopping it.
- **Everybody** is hurt by blasts and fire, the thrower too. Walls protect. Violet light harms only infected.
- **The flare gun** launches `throwable.flare` in the same way.

| Item | Does |
| --- | --- |
| Bottle | staggers who it hits, and is heard nearby |
| Firecrackers | bang for five seconds, heard far away |
| Petrol bomb | burning ground |
| Pipe bomb | a blast after a short fuse |
| UV flare | light that burns infected |

## For other features

- **A character that throws:** `WeaponThrown.launch(ThrowableDef.by_id(id), thrower, place, team)`.
- **Who threw it:** damage from a blast or fire has no `source`, because its victims cannot know. The thrower is in `meta.thrower`; check that it is still valid. A direct hit has the thrower as `source`.
- **Damage around a place:** `WeaponBlast.hurt(...)` on one level, behind walls or not.

- **A character with a gun:** add a `WeaponShooter` with its `team`, and call `shoot(def, direction, spread_scale)` in a physics frame, at most every `fire_seconds`.
- **Damage to a weapon,** such as acid: `WeaponHands.of(player).weapon.wear(uses)`, then `WeaponHands.refresh()`.
- **A new weapon:** an item of the category `weapon`, a definition in `content/weapons/`, and the pictures `icon.*` and `sprite.weapons.<name>`. A melee weapon says in `moves` which moveset it is `like` and how it differs; a gun needs a moveset under `held` in `content/tuning/combat.json`.
- **A new mod:** an item and a definition. Factors, a second hit, wounds and a light need no code.
- **Who fired:** `DamageInfo.source` is the shooter and `meta.weapon` the weapon. `Events.combat.attack_started` has the kind `shoot`.

## Tuning

`content/tuning/weapons.json`

| Group | Meaning |
| --- | --- |
| `wear` | when a weapon weakens, how much, when guns jam, and when the display warns |
| `aim` | walking speed while aiming, how the spread settles, `hasty_spread` as a factor on the gun's own spread |
| `throw`, `blast` | time between throws, shortest throw, and the share of blast damage at the edge |
| `muzzle_m` | distance from the shooter where the flash appears |

All numbers of a gun are in `content/weapons/guns.json`, those of a throwable in `content/throwables/throwables.json`, and every field is described in `_schema/schema.json`.

## Debug

`weapon`, `wear <0-100>`, `rounds [number]` and `mod <name|none> [slot]` change the weapon in the hand. `give pistol_rounds 20` helps too.

## Known gaps

- Objects in the air and burning ground are not saved. They last for seconds.
- Only roofs of compiled maps count as roofs for throws.
- The pictures are simple and have no relief, unlike the generated art.
- Shots always go for the torso.
- Infected do not walk around fire.
