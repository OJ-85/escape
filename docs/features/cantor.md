# The Cantor

An infected of Coldwater Valley that stays behind the others and hums. It builds on the types that keep their distance in [infected_types.md](infected_types.md).

- **The hum** is its special: it draws breath for `special_windup_s`, hums for `hum_seconds`, then rests for `special_rest_s`.
- **Infected** within `hum_reach_m` get `CantorFervour`: they move faster and take less damage, until about a second after the hum stops. Their bodies look brighter. The hum wakes nobody.
- **The player** gains `viral_load_per_second` while it reaches them. A respirator does not help.
- **What stops it:** anything solid in between, such as a wall or a closed door; a stagger; its death. It is weak and slow to fight back.

At night one at most comes with a wave, see `content/night_spawns/cantor.json`. On maps: `S spawn enemy=enemy.cantor state=dormant`. It belongs behind others, with a wall or a pillar for the player nearby.

`CantorFervour.give(infected, def)` can be used by other things that strengthen infected. `def` needs the params `fervour_seconds`, `fervour_speed` and `fervour_damage_taken`.

The numbers are in `content/enemies/cantor.json`. They are first guesses that nobody has played.
