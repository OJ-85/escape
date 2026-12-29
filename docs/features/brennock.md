# Brennock

The second region: the downtown of a river city, 6 by 5 blocks, where the roofs are the safer streets. The player arrives over the bridge from Millrace in the west. The way on to The Stacks is the freight tunnel in the east. Every seed deals the city anew.

![One dealing of the city](brennock/region.jpg)

## Places

| Kind | Places |
| --- | --- |
| Landmarks, always there | `bridgehead` (start, crossing), `bus_terminal` (settlement of the Holdouts), `tv_mast`, `crash_tower`, `parking` (the Roost), `hotel`, `subway` and `hospital` (dens), `cannery_loft` and `print_works` (hideouts), `freight_tunnel` (crossing) |
| 13 or 14 of these 14 | `tenement_ash`, `tenement_elm`, `brownstones`, `office_block`, `bank`, `department_store`, `theatre`, `library`, `precinct`, `market_hall`, `boxing_gym`, `arcade_row`, `city_hall`, `garnet_square` |

The files are `content/locations/brennock/<place>.map`. The rules for where they may stand are in `content/regions/brennock.json`, described in [worldgen.md](worldgen.md).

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

## Known gaps

- `weak_roof`, `car_alarm`, `roost`, `roost_nest` and `roost_light` are on the maps, but nothing answers to them yet.
- The people of the region have nothing to say yet.
- All numbers are first guesses that nobody has played.
