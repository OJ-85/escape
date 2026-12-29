# Combat

Melee, damage and injuries, for the player and everyone else. Try it with `make run ARGS="--sandbox=combat"`.

## Parts

Add these below any entity. Each works without the others, except that a `HealthComponent` is needed.

| Node | Does |
| --- | --- |
| `CombatBody` | Resistance by material, limb damage, stagger, knockback. `profile` names a body in the tuning file. |
| `CombatWounds` | Bleeding and fractures: `inflict`, `treat`, `has` |
| `MeleeAttacker` | Attacks, shove and block: `attack_light`, `begin_heavy`, `release_heavy`, `shove`, `set_blocking`, `cancel`. Its global rotation is the direction of attack. |

Place `CombatBody` before `MeleeAttacker` in the scene, because the attacker looks it up when ready. `player_combat.tscn` adds all three to the player through the `player` slot, with `MeleePlayerInput` to drive them. `CombatHitStop` is a world system.

## Rules

- **Attack:** wind-up, active, recovery. A press up to `buffer_seconds` early is remembered. The third light attack in a row is a finisher.
- **Heavy:** strikes on release. Held for `charge_seconds`, it becomes a charged attack.
- **Shove:** no damage, but staggers an ordinary body and pushes it back.
- **Block:** stops most of a melee hit from the front, at a price in stamina. Without enough stamina the guard breaks and the hit lands whole.
- **Reach:** a swing hits everyone in its arc on its own height level, never through a wall or closed door. The door itself can be hit. Any attack gets this by using `WalledHitbox` instead of the core `Hitbox`; infected strikes do.
- **Stagger:** hits add stagger points. At the body's `poise` it staggers: attacks stop and movement is 0.
- **Mercy:** for `mercy.seconds` after a blow of an infected, the player shrugs off others that are no heavier, so a crowd cannot kill within a second. Acid, gas and bleeding go on.
- **Limbs:** a limb hurtbox decides the limb. On a body with one plain hurtbox, `aim_limb` does. The player goes for the legs by attacking while crouched. Broken legs slow, broken arms halve damage.
- **Wounds:** the chance is the damage taken times the value for its type. A blocked hit causes none. Bleeding ends with time, a fracture only with treatment.

## Fitting it to an entity

- **Movement:** if the root has `var speed_modifiers: Array[Callable]`, combat adds callables without arguments that return a speed factor. The owner multiplies them in every physics frame.
- **Reactions:** if the root has `reacts_to_hits`, `CombatBody` turns it off and handles stagger and knockback itself. If the root has a method `stagger(seconds)`, it is called.
- **Knockback and lunges** move the root with `move_and_collide`. `DamageInfo.knockback` is in metres for a body of weight 1, and `DamageInfo.stagger` is in points.
- **Weapons** bring their own moves: `MeleeAttacker.of(player).moveset = MeleeMoveset.new(TuningTable.new(id, values), type)`. The keys are those under `movesets` in the tuning file. `damage_scale` is for wear and perks.
- **What the player holds** decides the moves: `held` in the tuning file names a moveset for each item, and anything else means bare fists. `CombatHands` does this, and puts the first weapon found into an empty hand. While a usable item is held, light attack uses it and does not swing.
- **Impact:** `CombatImpact.show` plays the sound, effect, shake and hit-stop of a hit. Call it for attacks that do not come from a `MeleeAttacker`.
- **Overrides:** `CombatBody.overrides` replaces single numbers of the body's profile.
- **Guns and menus** turn off `MeleePlayerInput.enabled` while they use the same buttons.
- **Saving:** the player's injuries are saved. Others call `save_state` and `load_state` on `CombatBody` and `CombatWounds`.
- **Player:** a dodge cancels the attack under way, and attacks are ignored while `has_control()` on the root is false.

Stamina recovery, dodging and `Events.player.died` belong to the player feature.

## Tuning

`content/tuning/combat.json`

| Group | Meaning |
| --- | --- |
| `damage.resistance` | Share of each damage type that gets through a material. Missing means all. |
| `bodies` | Material, weight, poise and limbs of each kind of body. A limb's `damage` is the share that reaches health. |
| `limbs`, `wounds` | Effects of broken limbs and wounds |
| `melee`, `block`, `movesets` | Timing, guard and the moves of each weapon |
| `hit_stop`, `shake` | Weight of a hit on screen. A blow that kills multiplies both by `fatal_scale`. Hit-stop can be turned off in the settings. |
| `player.moveset` | What the player starts with |

The reference target has 60 health and falls to three light hits with the pipe.

## Asset and effect IDs

`sfx.combat.swing`, `sfx.combat.block`, `sfx.combat.hit_<type>`, and the effects `fx.combat.hit` and `fx.combat.block` with `direction` and `type`.

## Debug

`hurt <amount> [type] [limb]`, `wound <bleeding|fracture|none>`, `moveset <id>` and `refresh`, all on the player.
