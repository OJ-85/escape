# The main story: acts 2 and 3

Sixteen steps from the Brennock terminal to the last night in front of the Line. Content for [quests.md](quests.md), [dialogue.md](dialogue.md) and [npc.md](npc.md). It follows [act1.md](act1.md). IDs begin with `main.`, files are named `main_story` or lie in a folder `main`.

`make run ARGS="--sandbox=main_story"` opens a field with every place and person, a row for each region, so the story can be played without the regions.

## What a region provides

The story knows nothing about maps except these names. Put each marker in a place that is always there, and never behind a lock or a boss. A `use` marker works only while the story asks for it.

| Region | Marker | Where |
| --- | --- | --- |
| Brennock | `brennock.terminal.hall` | where a newcomer enters the bus terminal |
| | `brennock.crash.recorder use=main.use.recorder hold=3` | on a roof, at the crashed helicopter |
| | `brennock.tunnel.switch use=main.use.switch hold=3` | at the crossing to The Stacks |
| The Stacks | `stacks.dock.hall` | where a visitor enters the Ferrymen dock |
| | `stacks.campus.archive use=main.use.archive hold=3` | on the Ostrander campus |
| | `stacks.campus.lab use=main.use.lab hold=3` | another room there |
| | `stacks.yard.fuel use=main.use.fuel hold=4` | at the fuel train in the rail yard |
| | `stacks.crossing.gate use=main.use.gate hold=3` | at the crossing to Coldwater |
| Coldwater | `coldwater.choir.aurel` | where Mother Aurel stands |
| | `coldwater.solvay.notes use=main.use.notes hold=3` | a cabin or cold store away from the hall |
| | `coldwater.crossing.gate use=main.use.gate hold=3` | at the crossing to the Buffer |
| The Buffer | `buffer.parley` | neutral ground, without troops who shoot on sight |
| | `buffer.relay.beacon use=main.use.beacon hold=4` | in the relay station |
| Every region | any ID with `radio=npc.act1.wren` | a radio set in each hideout, and in the terminal |

The crossings `crossing.brennock_stacks`, `crossing.stacks_coldwater` and `crossing.coldwater_buffer` stay shut until the story opens them.

## People

Place them with `spawn npc=<id>`. They cannot be killed, and they have no faction, because people of a hostile faction refuse to talk and the story would stop.

| Person | Who | Lives |
| --- | --- | --- |
| `npc.main.osei` | Marguerite Osei, leads the Holdouts | Brennock, terminal |
| `npc.main.sayre` | Emmett Sayre, sells papers | Brennock, terminal |
| `npc.main.tran` | Josie Tran, rigger | Brennock, terminal |
| `npc.main.brandt` | Tobias "Toll" Brandt, leads the Ferrymen | The Stacks, dock |
| `npc.main.kowal` | Magda Kowal, boat mechanic | The Stacks, dock |
| `npc.main.lindqvist` | Ruth Lindqvist, retired mine surveyor | Coldwater, a mining town |
| `npc.main.aurel` | Mother Aurel, leads the Choir | Coldwater, `coldwater.choir.aurel` |
| `npc.main.solvay` | Dr. Imre Solvay of Ostrander | Coldwater, the choir hall |
| `npc.main.hale` | Corporal Hale, wants out | The Buffer, where the player arrives |
| `npc.main.reyes` | Captain Dana Reyes of the Authority | The Buffer, `buffer.parley` |
| `npc.main.wren` | Wren in person | The Buffer, inside the relay station |

Add jobs to them with `topic` conversations.

## Evidence

`item.evidence_orders`, `item.evidence_ledger` and `item.evidence_tape`, all tagged `evidence`. The story hands them out in Brennock, The Stacks and Coldwater.
