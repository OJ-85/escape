# The way out below the Line

The escape route Under: a drift of the No. 6 mine in Coldwater Valley runs east below the wall. Try the last step with `make run ARGS="--sandbox=under"`. The route itself is built as [escape.md](escape.md) describes.

## The steps before

The route is pinned to the board once Ruth Lindqvist has talked of the mine (`main.under_lead`). Choosing it starts five quests, `quest.under.*`, which can be done side by side.

| Need on the board | How |
| --- | --- |
| The survey | Ask Ruth, dig up the last sheet at Company Row, bring it back |
| Three charges | Pike in the Buffer makes three caps for 2 electronics and a battery, and more for 1 electronics each. A charge is a cap, 3 chemicals and tape at a workbench of tier 2. |
| Respirator, three filters | found, bought or made, and packed at the board |
| The den | break `den.coldwater.mine`, see [deep_choir.md](deep_choir.md) |
| The lamps | with the survey, and the den broken: two cans of fuel in the dynamo at the pithead |

## The last step

The hatch in front of the pithead leads into the gallery, `content/routes/under/under_gallery.map`.

1. **The crawl.** Three roof falls close the way. A charge is set from the west side, burns for six seconds and hurts everybody near it. It can be heard far away.
2. **The failing light.** Each of the three sections has lamps that run down from the moment the player enters it. When they go out, what sleeps in that section wakes. A relay brings some light back, less every time, and is heard. A companion who can `repair` gets half as much again out of it.
3. **The air** behind the second fall is bad. It uses the packed filters first, and then raises the Viral Load.
4. **The run.** The third charge brings the mine down. The front follows the gallery at a steady speed, and buries whoever it catches. Loose stones fall a moment after the player comes near, and miss whoever keeps moving.

Who dies in the gallery fails the quest, and the plan goes back to the board with everything still packed. Those who were killed stay dead, the falls are closed again. Leaving by the ladder is allowed and loses nothing.

### The time to beat

From the blast to the ladder, as `UnderCollapse.par_seconds` works it out. The bot needs 20.7 seconds at a sprint and 27.1 at a jog.

| Story | Standard | Harsh | One Life |
| --- | --- | --- | --- |
| 39.4 s | 31.4 s | 27.4 s | 31.4 s |

`test_under.gd` runs it on each difficulty.

## Parts

| Part | Does |
| --- | --- |
| `UnderSystem` | One per world: `UnderSystem.current(tree)`. The gallery, what has been done in it, failing, saving. |
| `UnderCurrent` | The rules of the lamps, without a world |
| `UnderCollapse` | The roof coming down |
| `UnderPanel` | Lamps, clean air, charges, and how far behind the roof is |
| `things/` | What the map places, one script for each marker below |

| Legend type | Keys |
| --- | --- |
| `under_section`, `under_crawl`, `under_air` | `size=<w>x<h>` to the right and down, `up`: cells above the marker. A section has a name in `section`. |
| `under_lamp`, `under_relay` | `section` |
| `under_fall` | `n` from 1 to 3, `size` |
| `under_path` | `n` from 0: the corners of the way that the collapse takes |
| `under_rock`, `under_hatch` | |

After a change to the map run `python3 tools/mapc/mapc.py content/routes/under/under_gallery.map`. `tools/validate/check_under.py` checks the rest.

The dynamo and the tin at Company Row are not on the maps of the region. `UnderSystem` puts them beside markers that are.

## For other features

| Condition | Fields |
| --- | --- |
| `route_packed` | `route` and `need`: whether everything of one requirement of any route is in its bag |
| `under_step` | `step`: `down`, `fall_1`, `fall_2`, `fall_3` or `out` |

- Companions who are with the player come along and count as saved. The collapse does not hurt them.
- The ending is `ending.under` in `content/endings/under.json`, with a slide more if `main.wren_ally` is set. The texts are first versions.

## Tuning and debug

`content/tuning/under.json`. Values with `story`, `standard`, `harsh` and `one_life` are read by difficulty.

`under` describes the state. `under ready` packs and learns everything, `under go` also climbs down where the player stands. `under blow`, `dark` and `out` skip ahead.

## Known gaps

- All numbers are first guesses. A bot with a bat and three bandages gets out in about two of three runs. No person has played it.
- What the player drops on dying in the gallery lies there until the next try.
- The things in the gallery use pictures of other places. It has none of its own.
