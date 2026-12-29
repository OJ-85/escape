# Dens

Dark places below the surface where the Pale sleep by day. The player goes down to break the den, and it can be done without a fight. Try it with `make run ARGS="--sandbox=dens/clinic"`, or `dens/station` or `dens/school`.

## Rules

- **The pack** sleeps by day. At night nobody sleeps. Each infected wakes by the usual rules, see [infected.md](infected.md).
- **Unrest** is how close the whole pack is to waking, from 0 to 100. Every noise louder than careful steps adds to it, silence lets it settle. When it is full, all of them come to the noise. Crawlers and lurkers stay in ambush.
- **The air** raises the Viral Load, or uses up the filter of a respirator.
- **Breakers** bring the lamps of their circuit back for 16 seconds, then trip and rest for 14. Throwing one is loud. The light blinds whoever is awake in it and wakes whoever sleeps in it.
- **Growths** give bloom, and more of it at night.
- **The heart** can be heard beating. Cutting it out breaks the den: whatever is still asleep dies, whatever is awake has to be fought. It lies among roots that light up with each beat. In a den with a boss, the boss is the heart, and the first breaker wakes everybody. See [den_mother.md](den_mother.md).
- **A cleared den** has clean air and light that stays, and may open a hideout.

## Adding a den

1. The place on the surface is an ordinary location with one `den` marker on the street, on open floor.
2. Write the inside as `content/dens/<region>/<name>.map`, on the level `below`. It needs one link to the street. The game puts that link exactly below the `den` marker, so the inside may be larger than the building. Keep other locations with a `below` level away from it.
3. The map checks start at an exit, so add a level `street` with only `sE`: the other end of the link and an exit. It is never built.
4. Write `content/dens/<region>/<name>.json`. The fields are described in `content/dens/_schema/schema.json`.
5. Compile it with `python3 tools/mapc/mapc.py content/dens/<region>/<name>.map`. `tools/validate/check_dens.py` checks the rest.

| Legend type | Keys |
| --- | --- |
| `breaker` | `circuit`: a word that names what it feeds |
| `den_lamp` | `circuit`, `radius_m`, `colour` |
| `den_growth`, `den_heart` | |
| `spawn` | as everywhere, usually `state=dormant`. No `chance`, because the pack has to be counted. |

Leave a way to the heart that keeps more than 2.5 metres from every sleeper, or a stealth clear is not possible.

## How it works

`DenSystem`, one per world, adds the inside to the world when the player goes in and takes it away when they are not there any more, whether by the stairs, by death or by a command. The infected are remembered through their save IDs. Those born during a fight are not. A boss is healed.

| Class | Role |
| --- | --- |
| `DenSystem` | Opening, closing, waking, breaking, saving |
| `DenDef`, `DenState` | What a den is, and what the run remembers of it |
| `DenUnrest`, `DenPower` | The two meters: noise and wiring |
| `DenEntrance`, `DenBreaker`, `DenLamp`, `DenGrowth` | The things on the maps |
| `DenPanel` | The state of the pack, top left |

## For other features

- `DenEvents.bus()` has `den_entered`, `den_left`, `den_woke`, `den_cleared` and `circuit_changed`.
- Quests and conversations have the condition `den_cleared` with `den`.
- `DenSystem.current(tree)`: `is_open()`, `is_lit(point)`, `lit_by(point)`, `state_of(id).is_cleared`.
- `unlocks_hideout` in a definition names a location whose hideout cannot be claimed before the den is cleared. It uses `claim_rules` of `Hideout`. The clinic does this for the radio shop.

## Tuning

`content/tuning/dens.json`: `unrest`, `breaker`, `growth`, `heart` and `look`. The length of the sound `sfx.dens.heart` is twice `heart.beat_seconds`. All numbers are first guesses.

## Debug

`den` describes the open den. `den enter millrace.clinic` opens one below the player, and `den leave`, `wake`, `light` and `break` do what they say.

## Known gaps

- The infected do not follow the player up the stairs.
- The night director sends its waves to the street above.
