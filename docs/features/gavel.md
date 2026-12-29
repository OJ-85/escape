# Gavel

The boss of The Buffer, a hunter drone over the impact range (`location.buffer.gavel_field`). Try it with `make run ARGS="--sandbox=buffer/gavel"`.

## The fight

- **In the air its armour holds** (`armour.air`). It keeps its distance and fires bursts. The two ruins and the short walls stop them.
- **It marks the ground** where its prey stands and falls there `dive.mark_s` later. The mark does not move, so walking away is enough. Standing still costs almost half a life.
- **On the ground it is open** (`armour.down`), for `down.plain_s` seconds.
- **A mine under it** takes a good part of its health and keeps it down for `down.mine_s`. So stand beside a mine, not on it, and run when the ring appears.
- **Below `frantic.below`** of its health it falls again and again.
- **It guards its field.** Whoever goes further than `leash_m` from its nest is let go, and then it repairs itself.

The display shows its health, golden while it is open. Whoever keeps hitting it in the air is told about the mines. Nothing in the main story needs it dead, only a job of Pike in the culvert camp.

## Tuning

`content/tuning/gavel.json` and `content/enemies/humans/gavel.json`. The bot in `tests/scenario/gavel/gavel_tactics.gd`, with the fire axe and three bandages, won 7 of 8 trial fights in 37 to 46 seconds, before its bullets were made stronger (from 3 to 5 damage). One that only swings dies with Gavel above 40 percent. No person has played it.

## How it works

`Gavel` builds on `HumanDrone`, see [humans.md](humans.md). `GavelMark` draws the ring above the dimmed parts of the picture, `GavelLook` the machine and its shadow, `GavelBar` the display. The mines are those of [military.md](military.md).

## Known gaps

- No music of its own and no ending scene.
- The fight itself is not saved. After loading it is calm, in the air, with the health it had.
- A mine that is gone stays gone, so a second try has fewer of them.
