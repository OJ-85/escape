# Combat

Melee, damage and injuries, for the player and everyone else. Try it with `make run ARGS="--sandbox=combat"`.

## Parts

Add these below any entity. Each works without the others, except that a `HealthComponent` is needed.

| Node | Does |
| --- | --- |
| `CombatBody` | Resistance by material, limb damage, stagger, knockback. `profile` names a body in the tuning file. |
| `CombatWounds` | Bleeding and fractures: `inflict`, `treat`, `has` |
| `MeleeAttacker` | Attacks, shove and block: `attack_light`, `begin_heavy`, `release_heavy`, `shove`, `set_blocking`, `cancel`. Its global rotation is the direction of attack. |

Place `CombatBody` before `MeleeAttacker` in the scene, because the attacker looks it up when ready. `CombatContact`, on the player only, gives the infected a body to run into. `player_combat.tscn` adds all three to the player through the `player` slot, with `MeleePlayerInput` to drive them. `CombatHitStop` is a world system.

## Rules

- **Attack:** wind-up, active, recovery. A press up to `buffer_seconds` early is remembered. The third light attack in a row is a finisher.
- **Heavy:** strikes on release. Held for `charge_seconds`, it becomes a charged attack.
- **Shove:** no damage, but staggers everybody in front, pushes them back, and topples infected who stand behind them.
- **Block:** stops most of a melee hit from the front, at a price in stamina. Raised within `block.parry.seconds` before the blow it is a parry: no harm, some stamina back, and the attacker is thrown off balance, a very heavy one by two in quick succession. A guard that was up a moment ago does not count, and a charge cannot be parried. Without enough stamina the guard breaks and the hit lands whole.
- **Open to blows:** a heavy attack is knocked out of the hands by a blow during its wind-up, and takes longer to recover from when it misses. A light attack is neither.
- **Off balance:** a staggered body takes `staggered_damage` times the damage. So parry or shove first, then strike hard.
- **Swings:** `traits.swings` names the animation of the light blow, the finisher and the heavy blow in `content/rigs/player.json`. Spears thrust, knives slash and then stab, hammers come down from overhead, and pipes, axes and sledges finish with a backhand.
- **Crowds:** a swing hits the nearest body whole and each further one with the share `carry`, up to `bodies` of them. Only a shove hits everyone.
- **Holding up:** a hit too light to stagger still delays the blow that is being wound up, up to `strike_delay_limit_s` in `infected.json`.
- **Contact:** the player and the infected push each other apart, and everyone in the way costs speed. A dodge slips through, and the way back is always open.
- **Reach:** a swing reaches those in its arc on its own height level, never through a wall or closed door. The door itself can be hit. Any attack gets this by using `WalledHitbox` instead of the core `Hitbox`; infected strikes do.
- **Stagger:** hits add stagger points. At the body's `poise` it staggers: attacks stop and movement is 0.
- **Mercy:** for `mercy.seconds` after a blow of an infected, the player shrugs off others that are no heavier, so a crowd cannot kill within a second. Acid, gas and bleeding go on.
- **Limbs:** a limb hurtbox decides the limb. On a body with one plain hurtbox, `aim_limb` does. The player goes for the legs by attacking while crouched. Broken legs slow, broken arms halve damage.
- **Crawling:** infected with both legs broken fall on their belly (`crawl` in `infected.json`): slow, with a short reach, and no longer in the way. Heavy blows do `limbs.heavy_blow_factor` times the damage to limbs, so one aimed heavy blow with a pipe is enough for a husk.
- **Wounds:** the chance is the damage taken times the value for its type. A blocked hit causes none. Bleeding ends with time, a fracture only with treatment.

## What the player sees and hears

- **A charge** draws the weapon back as far as it is loaded, with a tick and a glint when it is full (`CombatFeedback`).
- **A refused blow** for lack of stamina gives a gasp, at most every `feedback.gasp_rest_seconds`, and the stamina bar flashes.
- **A parry** rings and sparks.
- **The event domain `melee`** (`MeleeEvents`) has `refused` and `parried`, for the interface and lessons. The lessons about parrying and breaking legs are in `content/extensions/tutorial_lessons/combat.json`.
- **The view comes closer** while somebody hunts the player nearby (`CombatCamera`, numbers in `camera`): `view_width_m` instead of the usual width, but wide enough for every hunter within `near_m`. Not in boss fights, and `setting.combat.close_camera` turns it off.

## Families of weapons

The `traits` of a moveset say what is special about it. Every weapon that is `like` it shares them.

| Moveset | Bodies | Its rule |
| --- | --- | --- |
| `knife` | 1 | opens bleeding wounds (`bleed_chance`), quicker takedowns (`takedown_seconds`) |
| `hammer`, `sledge` | 1, 2 | whoever loses balance stays down longer (`down`) |
| `pipe` | 2 | holds up blows the longest (`delay_seconds`) |
| `axe` | 3 | cleaves: little is lost from body to body (`carry`) |
| `spear` | 1 | keeps its target from coming closer (`pin_seconds`), long but narrow |

Heavy attacks deal 1.3 times the damage per second of light ones.

## Balance

No strategy should win everywhere. Measured with a pipe wrench and bots that follow one rule, 10 fights each, at 100 health without healing. A cell gives the average health lost, and the wins where not every fight was won:

| Strategy | 1 husk | 3 husks | 6 husks | 3 sprinters | Brute |
| --- | --- | --- | --- | --- | --- |
| Only light | 17 | 43 | 1 of 10 | 33 | never |
| Only heavy | 0 | 29 | 2 of 10 | 9 of 10, 70 | never |
| Shove, then heavy | 0 | **4** | never | 8 of 10, 44 | never |
| Parry, then heavy | 0 | 16 | 8 of 10, 77 | **29** | **20** |
| Give ground, turn on the first | 17 | 10 | **13** | 52 | never |
| All of them, as it fits | 0 | 7 | 4 of 10, 83 | 32 | 24 |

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
| `camera`, `feedback` | The closer view, and how often a gasp may sound |
| `player.moveset` | What the player starts with |

The reference target has 60 health and falls to three light hits with the pipe.

## Asset and effect IDs

`sfx.combat.swing`, `sfx.combat.block`, `sfx.combat.hit_<type>`, and the effects `fx.combat.hit` and `fx.combat.block` with `direction` and `type`. The feedback uses `sfx.combat.ready`, `sfx.combat.parry`, `fx.combat.ready` and `fx.combat.parry`.

## Debug

`hurt <amount> [type] [limb]`, `wound <bleeding|fracture|none>`, `moveset <id>` and `refresh`, all on the player.
