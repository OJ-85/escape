# The Signal route

Tell the outside what the state has hidden, over the mast of Channel 9 in Brennock. The only route that stops Operation Cauterize for everybody. Try its last night with `make run ARGS="--sandbox=signal"` and go to the transmitter.

## The steps

The lead comes from Act 1 (`act1.signal_lead`). Choosing the route on the board starts `quest.signal.mast`.

| Step on the board | How |
| --- | --- |
| Three pieces of evidence | `item.evidence_orders`, `item.evidence_ledger` and `item.evidence_tape` from the main story, packed on the board |
| Transmitter | Look at it, take the valve from the X-ray room of the hospital, bring four electronics, fit them |
| Power | Two cans of fuel into the generator of the building |
| Feed line | Clamp it to the mast on the roof |
| Wren | Trusted in Act 1 (`act1.wren_trust`), then called from the radio in the transmitter room |

Osei and Tran in the bus terminal can be asked for help. It is optional: Osei keeps some of the infected away, and both give materials.

## The last night

`quest.signal.finale` goes through `there`, `ready`, `hold` and `answer`. `SignalSystem` runs what happens during them.

- **Going on the air** works only after nightfall and while enough of the night is left. Otherwise the player can wait for the next one, up to 72 hours.
- **Three reels** go out one after another, 110 minutes each. Time counts only while the transmitter works, has power, has a reel on, the feed line is up and the player is in the building. The panel says what is missing.
- **The feed line trips twice**, and its breaker is on the roof.
- **The corridor opens** at 06:00 when everything is sent, or at 05:00 when Captain Reyes is an ally. Then Wren asks what to tell the world, and the answer ends the run.
- **It is lost** when the player dies or day breaks first. The route goes back to the board with everything still packed.

The building is a home for the night director from the moment it has power, so its outer doors take boards, and lamps and traps can be set up. Nobody sleeps there and nothing is stored.

## Parts

| Part | Does |
| --- | --- |
| `SignalBroadcast` | What has gone out. Pure arithmetic, saved |
| `SignalNight` | Budget and waves of the siege, made from the usual night of the director |
| `SignalMast` | The building: its doors, boards, and what the infected should break next |
| `SignalSystem` | World system. The state of the siege, its waves, the corridor. Saved as `signal` |
| `SignalTransmitter` | `signal_transmitter` on a map. Started, loaded and mended by the player, struck by the infected. A companion with `repair` helps to mend |
| `SignalFeed` | `signal_feed` on a map. The breaker on the roof |
| `SignalPanel` | The panel at the top of the screen |

The infected walk as if every door were open, and the director lets them beat only on the goal it gave them. `SignalMast.beat_on_doors()` lets them beat on any shut door of the building that they stand at. Without it a crowd of twenty waits in front of a door for the whole night.

## Numbers

All in `content/tuning/signal.json`. `siege.budget_factor` is on top of the usual night. It is below 1 because nothing is spent on events and every one of the infected comes for the mast. The difficulty counts by itself, because it scales the numbers of the director. `siege.least_day` keeps an early escape from getting an easy night.

- `tests/unit/signal/test_signal_night.gd` holds the budget of 100 nights on each difficulty inside its band.
- `tests/scenario/signal/` plays a short night with a defender, and the whole route in Brennock.
- `tools/signal/nightly.sh [seed...]` plays whole nights on all four difficulties and prints what they cost. It is day 38, and the defender has a shotgun with 80 shells, a vest, a helmet and boards on the doors, but no companion, trap or lamp. It has to hold more than half of the nights, and at least one on harsh. Run it after changing a number.

## For the endings

Flags that the last night leaves: `signal.corridor`, `signal.osei`, `signal.tran`, and one of `signal.said_names`, `signal.said_knew` and `signal.said_nothing` for the last answer. The slides are in `content/endings/signal.json`.

## Console

`signal ready` does every step for free, `signal start`, `signal sent` (this reel), `signal trip`, `signal lose`.
