# Viral Load and wounds

The infection in the player: where it comes from, what it gives and what it takes. The amount is the core meter `viral_load`, from 0 to 100. Try it with `make run ARGS="--sandbox=viral"`.

## Parts

| Part | Does |
| --- | --- |
| `ViralLoad` | On the player. The state, its effects, saving. `ViralLoad.of(player)` |
| `ViralBody` | Carries the effects out: health, strength, sight, sunlight, infected that ignore the player, the end at 100 |
| `ViralBites` | Bites raise the load |
| `ViralBreath` | Den air and gas raise the load, or use up the filter of a worn respirator |
| `ViralAir` | A place with den air. The gas of a burst infected is `GasCloud`, see [infected_types.md](infected_types.md). |
| `ViralVisions`, `ViralPhantom` | False ripples and figures that are not there |
| `ViralSense` | Draws infected that the player feels but does not see |
| `ViralScreen` | The look of each state: veins, pale colours, lighter darkness, glare |
| `ViralChoiceLayer`, `ViralChoiceScreen` | Picking a mutation |
| `ViralNotes` | The page in the journal: stages, costs and cures, from the tuning. In the slot `journal_notes`, which any feature can use for a page. |
| `ViralConditions` | Wounds, den air and the last seconds, above the status tag |

## States

| State | From | Gains | Costs |
| --- | --- | --- | --- |
| `clean` | 0 | | |
| `attuned` | 25 | senses infected within 6 m, a mutation | false sounds |
| `kin` | 50 | sees better in the dark, stamina returns faster, common infected leave a quiet player alone from 3 m away | daylight glare, worse prices, phantom figures |
| `turning` | 75 | sees fully in the dark, stronger blows | less health, the sun burns, most traders refuse |
| `lost` | 100 | | death after 20 seconds, or the ending `stay` for allies of the Choir |

- **Up:** a bite (8 points, once per grip), den air, tainted food, and anything that adds to the meter.
- **Down:** a suppressant (25 points), and sleeping under an ultraviolet lamp (3 points for a full night).
- **Bites:** an infected whose attack type is `bite` always bites. Blows of others may turn out to be bites, by `bite.chance_by_enemy`. A blocked hit never is one.
- **Common infected** are those with the tag `common`. They leave kin alone beyond `unnoticed.arm_m`. Hurting one provokes all within 8 metres for 20 seconds, and a noise of the player with a radius of `unnoticed.loud_m` or more provokes all who hear it. Those the night director has sent are never fooled.
- **Each night** as kin or worse adds `unnoticed.points_per_night` at dawn.
- **Maximum health** changes in proportion, so crossing a threshold neither heals nor hurts.
- **Sunlight** counts by how lit the player is. It leaves some health.

## Visions

- **Ripples** come from places the player does not see. Half of them have a sound too. Infected do not hear them.
- **Phantoms** look like husks and are drawn only while the player sees the place. They have no collision, no hurtbox and no group that others look for. One fades when the player comes within 3.5 metres, or after 7 seconds.

`ViralVisions`, `ViralScreen` and the choice are in the `play_systems` slot, so sandboxes of other features stay plain. `viral/viral_choice` is a yard that has them.

## Mutations

Data in `content/mutations/`. A mutation names the state that offers it and adds effects to those of the state. The choice opens once nobody has hunted or hurt the player for 4 seconds, and can be held back until the next day. A mutation sleeps while the load is below its state and wakes when it returns.

Three fit side by side, so each of the three states offers three:

| State | Mutations |
| --- | --- |
| `attuned` | Long sense, Knitting flesh, Cold stride |
| `kin` | Shaded eyes (no glare), One of them (provoked infected forget sooner), Red hunger (health for each infected killed) |
| `turning` | Ash skin (the sun does not burn), Pale carapace (the lost health returns), Rending hands (stronger blows) |

Perks and gear can have the effects `sense_m`, `night_vision` and `viral_gain` too. They come in through `ViralLoad.extra_sources`.

## For other features

```gdscript
var viral: ViralLoad = ViralLoad.of(player)
viral.add(6.0)                       # raise it, or lower it with a negative amount
viral.is_at_least(ViralLoad.KIN)
viral.price_factor()                 # for traders, on top of reputation
viral.is_trade_refused()
viral.effect(&"sense_m")             # any effect. ViralLoad.EFFECTS lists them.
```

- `Events.progress` announces `viral_load_changed` and `viral_state_changed`.
- **Dens:** add a `ViralAir` node with `size_m` to the entity of the den.
- **Respawning:** `Events.player.respawned` lowers a load above `lost.load_after_respawn` (60) to that, so that nobody wakes from a death as somebody turning.
- A new source only has to change the meter. The state follows in the next physics frame.
- `SensesSystem.sight_scale` and `field.night_vision` may be changed by others too. This feature adds and removes only its own share.

## Tuning

`content/tuning/viral.json`. `states` holds the threshold and the effects of each state. `max_health`, `melee_damage`, `price`, `speed` and `stamina_regen` are factors; the others add up. Every state lists all its effects, also those it shares with the one before.

## Debug

`infection` shows the state and every effect. `bite` and `gas` act on the player. `viral <0-100>` sets the load. `mutate [id|none]` picks a mutation, and `vision <ripple|phantom>` shows one while a run is played.
