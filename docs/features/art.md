# Art

Generated art, character rigs, short visual effects and the screen effects. The look itself is in the [style guide](../style/README.md).

| Part | Where |
| --- | --- |
| Generator and pictures | `tools/artgen/`, `assets/generated/sprites/`, `assets/manifest/art_<module>.json` |
| Rigs | `game/art/rig/`, `content/rigs/`, [rigs.md](../style/rigs.md) |
| Effects | `game/art/effects/`, `content/effects/` |
| Screen effects | `game/fx/post/` |

## Effects

Any feature emits `Events.fx.effect_requested(id, at, level, params)`. `params` may hold a `direction` and a `scale` for the mark. An effect is a definition in `content/effects/`: bursts of particles, a mark on the ground and a flash, each optional. An ID without a definition does nothing and is listed by the `effects` command.

Existing ones: `fx.combat.hit`, `fx.combat.block`, `fx.blood_pool`, `fx.dust`, `fx.debris`, `fx.sparks`, `fx.scorch`. When a player, infected or human dies, a blood pool appears by itself.

Marks stay until there are more than `effects.decal_limit`; then the oldest fades. They are not saved.

## Screen effects

`PostStack` grades the colours by time of day and adds vignette, film grain and a red pulse when the player is hurt. It covers the world and not the display. It is attached while a run is played, through the `play_systems` slot. Sandboxes leave it out, so that their golden pictures show only their own feature.

`PostStack.current(tree).set_tint(&"den", share)` mixes in another grade, such as on entering a den. Grades are tables in the tuning file.

## Tuning

In `content/tuning/art.json`:

| Group | Meaning |
| --- | --- |
| `rig` | how fast poses blend and legs turn, and the spring of a flinch |
| `effects` | how many marks and bursts exist at once |
| `post.grades` | one look per phase of the day, plus `den`. `shadows` and `highlights` are colour factors. |

The settings `setting.video.film_grain` and `setting.video.vignette` scale those two effects. `setting.video.brightness` lifts or lowers the dark of the finished picture. `UiBrightnessScreen` asks for it once, before the first run.

## Debug

- `effect <id>` shows an effect at the player. `effects` lists known and missing ones. `grade [name]` forces a screen look.
- Sandboxes: `art/style_test` (the reference street), `art/rigs` (walking and acting), `art/poses` (still poses).

## Performance

A rig costs about 0.03 ms per frame in a development build, and nothing while it is off the screen. 150 rigs in view at once took 4.5 ms in a cloud container.
