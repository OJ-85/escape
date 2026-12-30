# Brennock

The second region: the downtown of a river city, dense blocks with alleys between them, where the roofs are the safer streets. The player arrives over the bridge from Millrace in the west. The way on to The Stacks is the freight tunnel in the east. It has three ground plans, and every seed deals the city anew on one of them: `broadway`, where a wide avenue cuts across the blocks, `circle`, where the bus terminal stands on an island in the middle, and `canal`, where two bridges join the halves of the city.

![One dealing of the city](brennock/region.jpg)

## Places

| Kind | Places |
| --- | --- |
| Landmarks, always there | `bridgehead` (start, crossing), `bus_terminal` (settlement of the Holdouts), `tv_mast`, `crash_tower`, `parking` (the Roost), `hotel`, `subway` and `hospital` (dens), `cannery_loft` and `print_works` (hideouts), `freight_tunnel` (crossing) |
| 7 or 8 of these 14 | `tenement_ash`, `tenement_elm`, `brownstones`, `office_block`, `bank`, `department_store`, `theatre`, `library`, `precinct`, `market_hall`, `boxing_gym`, `arcade_row`, `city_hall`, `garnet_square` |

The files are `content/locations/brennock/<place>.map`. The rules for where they may stand are in `content/regions/brennock.json`, described in [worldgen.md](worldgen.md).

## Scenes and what has happened

- **Scenes:** 14 to 16 small ones from a pool of 40 stand on the open ground, such as a newsstand, a tour bus or a queue of numbered tickets. More than a third hold something that exists nowhere else (`content/items/brennock_finds.json`, found through `content/loot/brennock/scenes.json`).
- **Conditions:** in every run one quarter lies under the dust of a collapse, burnt in a riot, or is overgrown by the infection, with two scenes that stand only there.
- **Shared between two runs:** about 60 % of the places, scenes included. `test_brennock_runs.gd` allows 65 %.
- **Packs:** a sprint from the bridge to the tunnel costs 31 health by day. At night it costs 91, and 14 of 20 runners die. `tests/scenario/run_brennock/` keeps watch.

No quest, job or person may count on a place that is not always there.

## The ground plans

Places stand on building lots (`lots`), 42 by 42 cells each with 5 m between them for an alley. A new plan needs more lots than a run fills, about 20 besides the two large spots, and no gap of more than 60 m between the parts of the city, or the roofs cannot be joined.

## The roofs

![Catwalks and cables from roof to roof](brennock/roofs.jpg)

Every place except `garnet_square` has a roof with at least two ways off it, marked with `roof_port`. The region joins the ports of neighbours with catwalks, broken catwalks and pairs of cables, so the whole city can be crossed without touching the street. Each roof also has a pipe or stairs down.

The way from port to port on a roof may need a jump of at most 4 cells, with a low wall on either side.

## What other work can build on

- **Story markers:** `brennock.terminal.hall`, `brennock.terminal.radio`, `brennock.loft.radio`, `brennock.print.radio`, `brennock.crash.recorder` (on the roof), `brennock.tunnel.switch` and `brennock.mast.top` (on the roof).
- **People:** Osei, Sayre and Tran of the main story, and four of the region's own in `content/npcs/brennock.json`, all in the bus terminal.
- **Crossings:** `crossing.millrace_brennock` in the west and `crossing.brennock_stacks` in the east.
- **People who attack:** scavengers hold `boxing_gym`.

## Dens

| Den | Below | What makes it different |
| --- | --- | --- |
| `den.brennock.hotel` | the laundry | narrow rows of machines, and sprinters asleep by the heart |
| `den.brennock.subway` | the platforms | a train across the straight way, a bloater beside the detour |
| `den.brennock.hospital` | the morgue | a brute asleep in the middle, and the foulest air |

Each can be cleared without a sound. `test_brennock_dens.gd` does it. Sandboxes: `brennock/hotel`, `brennock/subway`, `brennock/hospital`. More in [dens.md](dens.md).

## Loot

Ordinary containers use the `loot.common` tables. `content/loot/brennock/` holds the rest: `caches.json` for roofs and other places that take a climb, and `locked.json` for what lies behind a lock.

## Add a place

As in [millrace.md](millrace.md), with one more rule: give it at least two roof ports, each two cells wide, on different sides. `make scenario FEATURE=brennock` crosses the city on foot and by roof, and plans the roofs of three more seeds. `tools/brennock/nightly.sh` does the same with ten seeds.

## Weak roofs and car alarms

- `weak_roof size=<w>x<h>` gives way under feet that run or land on it. Crouching and slow steps are safe. It cracks first, and a player who jumps in time gets off. A hole stays a hole.
- `car_alarm` belongs to a parked car north of it. Running past, blows and loud noises set it off, and it calls the infected. Disarm it from close by for a battery.

The numbers are in `content/tuning/brennock.json`. Sandboxes: `brennock/weak_roof`, `brennock/car_alarm`. The boss has a page of its own, [roost.md](roost.md).

## The jobs

All in `content/quests/brennock/jobs.json`, from the start of the region, for the Holdouts of the bus terminal.

| Quest | For | Job | Pay |
| --- | --- | --- | --- |
| `job_shelf` | Del Novak | six tins | lockpicks, batteries |
| `job_hotel` | Del Novak | break the hotel den | first aid kit, cloth |
| `job_ledger` | Del Novak | the book in the print works, then a choice | rounds and electronics, or more trust |
| `job_morgue` | Priya Raman | break the hospital den | suppressant, filters |
| `job_records` | Priya Raman | donor cards from the hospital | first aid kit, painkillers |
| `job_dressings` | Priya Raman | bandages and a splint | suppressant, energy drinks |
| `job_parts` | Roy Sadler | scrap and electronics | shock trap, UV lamp |
| `job_platforms` | Roy Sadler | break the subway den | fuel, shock coil |
| `job_marks` | Bex Alvarado | paint arrows on three roofs | grapple line, energy drinks |
| `job_roost` | Bex Alvarado | break the Roost | flare gun, flares |

Dens and the Roost also count when they were done before the job was given. A job may only use places in landmarks, because the others are missing in some cities. Novak also trades, see `content/traders/brennock.json`. Flags: `brennock.ledger_burned` or `brennock.ledger_read`.

## Known gaps

- All numbers are first guesses that nobody has played.
