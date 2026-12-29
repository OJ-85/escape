# Weapons

Wear, repair, mods and guns. Try it with `make run ARGS="--sandbox=weapons/range"`. Melee moves themselves are in [combat.md](combat.md).

## Parts

| Part | Job |
| --- | --- |
| `WeaponDef` | How a weapon wears and shoots, from `content/weapons/`. `weapon.pistol` belongs to `item.pistol`. |
| `WeaponModDef` | A mod, from `content/weapon_mods/`. `mod.uv_strip` is `item.uv_strip` while it is not fitted. |
| `WeaponStack` | One weapon as somebody owns it: `WeaponStack.of(item_stack)`. Wear, rounds and mods live in `ItemStack.state`, so they are saved with the item. |
| `WeaponHands` | The weapon in the player's hand, in the `player` slot. `WeaponHands.of(player)` |
| `WeaponShooter` | Fires a gun for any entity |
| `WeaponHud` | Rounds and condition, bottom right |

## Rules

- **Wear:** each hit or shot costs one use of `durability`. Below half, damage falls slowly. A broken weapon hits weakly and a broken gun does not fire. Nothing is destroyed, so it can always be repaired.
- **Jams:** a gun in bad condition can jam. Reloading clears it, and the round is kept.
- **Repair** costs a share of the full price, by how worn the weapon is.
- **Mods:** two slots, never the same mod twice. Taking one off returns it.
- **Aiming:** hold `block` with a gun in the hand, then `attack_light` fires. The spread starts wide and settles. Moving and firing widen it. Without aiming, a gun is a club.
- **Reloading:** `reload`, or firing an empty gun. Firing, a stagger or changing the weapon interrupts it. The shotgun loads shell by shell.
- **Shots** arrive at once, on the shooter's own height level. Walls and closed doors stop them, low cover does not. A shot at a door damages it.
- **Noise** comes from `noise` of the gun, however quietly the shooter walks. Mods can change it.
- **Bolts** can often be picked up where they ended.

## For other features

- **A character with a gun:** add a `WeaponShooter` with its `team`, and call `shoot(def, direction, spread_scale)` in a physics frame, at most every `fire_seconds`.
- **Damage to a weapon,** such as acid: `WeaponHands.of(player).weapon.wear(uses)`, then `WeaponHands.refresh()`.
- **A new weapon:** an item of the category `weapon`, a definition in `content/weapons/`, a moveset under `held` in `content/tuning/combat.json`, and the pictures `icon.*` and `sprite.weapons.<name>`.
- **A new mod:** an item and a definition. Factors, a second hit, wounds and a light need no code.
- **Who fired:** `DamageInfo.source` is the shooter and `meta.weapon` the weapon. `Events.combat.attack_started` has the kind `shoot`.

## Tuning

`content/tuning/weapons.json`

| Group | Meaning |
| --- | --- |
| `wear` | when a weapon weakens, how much, when guns jam, and when the display warns |
| `aim` | walking speed while aiming, how the spread settles, `hasty_spread` as a factor on the gun's own spread |
| `muzzle_m` | distance from the shooter where the flash appears |

All numbers of a gun are in `content/weapons/guns.json`, and every field is described in `_schema/schema.json`.

## Debug

`weapon`, `wear <0-100>`, `rounds [number]` and `mod <name|none> [slot]` change the weapon in the hand. `give pistol_rounds 20` helps too.

## Known gaps

- No loot table holds guns, ammunition or mods yet.
- The pictures are simple and have no relief, unlike the generated art.
- Shots always go for the torso.
