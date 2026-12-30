# Dens

Dark places below the surface where the Pale sleep by day. The player goes down to break the den, and it can be done without a fight. Try it with `make run ARGS="--sandbox=dens/clinic"`, or `dens/station` or `dens/school`.

## Rules

- **The pack** sleeps by day. At night nobody sleeps. Each infected wakes by the usual rules, see [infected.md](infected.md).
- **Unrest** is how close the whole pack is to waking, from 0 to 100. Every noise louder than careful steps adds to it, silence lets it settle. When it is full, all of them come to the noise. Crawlers and lurkers stay in ambush.
- **The air** raises the Viral Load, or uses up the filter of a respirator.
- **Breakers** bring the lamps of their circuit back for 16 seconds, then trip and rest for 14. Throwing one is loud. The light blinds whoever is awake in it and wakes whoever sleeps in it.
- **Growths** give bloom, and more of it at night.
- **The heart** can be heard beating. Cutting it out breaks the den: whatever is still asleep dies, whatever is awake has to be fought. It lies among roots that light up with each beat. In a den with a boss, the boss is the heart, and the first breaker wakes everybody. See [den_mother.md](den_mother.md).
- **Where the heart lies** differs from run to run: each den has two or three places for it, and the seed picks one. Bloom grows in the others.
- **Other ways in and out.** Most dens have more than their stairs. Some ways are open, some are barred until the player has taken the bar off from inside, and some only lead in, such as a skylight. Whoever falls through one is heard, unless something soft lies below.
- **Growth across a passage** parts for the infected. The player can cut it, which takes 4 seconds and is loud.
- **Water** is slow, and loud unless the player goes slowly. A pump runs it off for good, and every sleeper near it hears that.
- **A cleared den** has clean air and light that stays, and may open a hideout.

## The dens

Each has one idea of its own, so that a player can tell them apart in the dark.

| Den | Its idea |
| --- | --- |
| Millrace, clinic | A corridor in a ring round the boiler room. One arm of the ring is grown shut, and which one follows from the heart. A coal hatch leads out at the far end. |
| Millrace, station | A flooded passage with a dry ledge round it and a causeway to an island. The second stairs are on the other platform. Once pumped dry, a storm drain leads to the car park. |
| Millrace, school | The gym of the Den Mother: one open room. Also entered through a skylight from the roof, and left by the fire door. |
| Brennock, hotel | A laundry where sheets hang in rows, so nobody sees past the next one. Laundry, boilers, dryers and wine cellar lie in a circle. In by the laundry chute, softly; out by the delivery hatch. |
| Brennock, subway | A train fills the whole track, and the way to the other platform leads through its cars. Each platform has its own stairs. The pump room holds what is left of Otis. |
| Brennock, hospital | Two levels. The stairs between them are grown shut, and the lift shaft only leads down. Out by the hearse ramp. |
| Coldwater, creamery | A star. The Cantor stands in the round hall in the middle, and the quiet way goes round the outside, from room to room. Out by the cold store hatch. |
| Coldwater, sawmill | A burrow with no straight wall, and more than one way from each hollow to the next. In by a sawdust chute, softly; out by the pit hatch. |
| Coldwater, mine | The gallery of the Deep Choir. Also entered by an air shaft, and left by the old adit. |
| The Buffer, isolation ward | Two corridors of cells. Everybody sleeps behind a door, and nobody in the corridors, so the danger is in what the player opens. One patient dug through to the other corridor. Out by the airlock. |
| The Buffer, mine galleries | Tunnels that sappers of both sides mined. The mines hurt whoever treads on them, the pack as well. The sleepers lie in dugouts at the side. Out by the forward sap. |
| The Buffer, storm drain | It falls in steps that nobody climbs back: a basin, then the main drain with water between two ledges. Out only at the bottom, by the grate at the river. |
| The Stacks, cold store | One aisle that folds back on itself three times. Growth closes the short ways across, and the first stretch carries current until it is switched off. In by the hoist shaft from the roof, out by the loading hatch. |
| The Stacks, grain silos | Eight round silo feet on both sides of a belt full of dust, joined behind it by low gaps. In by the grain from the top of a silo, softly; out by the weighing pit. |
| The Stacks, refinery | The cracking floor of the Foreman. Also entered by a flue from the roof, and left by the pipe trench. |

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
| `den_growth` | |
| `den_heart` | `spot`: a name of its own for each of the two or three |
| `den_way` | `way`: a name. Once on the map of the shell, on the street or a roof, and once inside. `under=water`: only when pumped dry |
| `den_plug` | `size`, such as `1x3`: growth over these cells, to the right and down |
| `den_water` | `size`: water on every cell of that area whose ground is `tile.world.tunnel` |
| `den_pump` | |
| `den_drop`, `den_landing` | `line`: a hole inside the den, and where it ends |
| `spawn` | as everywhere, usually `state=dormant`. No `chance`, because the pack has to be counted. |

Every marker inside may have `only=<spot>`, or several with commas: then it is there only when the heart lies in one of those spots. Use it for sleepers near a heart and for `den_plug`, so that the way there differs as well.

For each spot leave a dry way from the stairs, and from every way that leads in, that keeps more than 2.5 metres from every sleeper, 4 from a caller, more than 1 from every mine, and needs no cutting. The check looks for it. It also wants nobody asleep within 7 metres of a hard landing.

The definition names the ways under `ways`, with their `kind`: `open`, `barred` or `drop`. Every den needs an `open` or a `barred` one.

**Drawing a den again:** give the map a new name. Then nobody is looked for where they stood in the old one: a player who saved inside stands at the stairs, and a den whose heart was cut counts as cleared.

## How it works

`DenSystem`, one per world, adds the inside to the world when the player goes in and takes it away when they are not there any more, whether by the stairs, by death or by a command. The infected are remembered through their save IDs. Those born during a fight are not. A boss is healed.

| Class | Role |
| --- | --- |
| `DenSystem` | Opening, closing, waking, breaking, saving |
| `DenDef`, `DenState` | What a den is, and what the run remembers of it |
| `DenUnrest`, `DenPower` | The two meters: noise and wiring |
| `DenLayout` | What differs from run to run: which heart, and `only` |
| `DenWay`, `DenDrop`, `DenPlug`, `DenWater`, `DenPump` | What makes one den unlike another. All are a `DenPart` |
| `DenEntrance`, `DenBreaker`, `DenLamp`, `DenGrowth` | The things on the maps |
| `DenPanel` | The state of the pack, top left |

## For other features

- `DenEvents.bus()` has `den_entered`, `den_left`, `den_woke`, `den_cleared` and `circuit_changed`.
- Quests and conversations have the condition `den_cleared` with `den`.
- `DenSystem.current(tree)`: `is_open()`, `is_lit(point)`, `lit_by(point)`, `state_of(id).is_cleared`.
- `unlocks_hideout` in a definition names a location whose hideout cannot be claimed before the den is cleared. It uses `claim_rules` of `Hideout`. The clinic does this for the radio shop.

## Tuning

`content/tuning/dens.json`: `unrest`, `breaker`, `growth`, `heart`, `drop`, `plug`, `water` and `look`. The length of the sound `sfx.dens.heart` is twice `heart.beat_seconds`. All numbers are first guesses.

## Debug

`den` describes the open den. `den enter millrace.clinic` opens one below the player, `den enter millrace.clinic east` with the heart in that spot, and `den leave`, `wake`, `light` and `break` do what they say.

## Tests

`tests/scenario/dens/den_test.gd` is the base for tests of dens. `check_quiet_ways(id)` clears a den for every spot of its heart without waking anybody, and finds the way by itself.

## Known gaps

- The infected do not follow the player up the stairs.
- The night director sends its waves to the street above.
