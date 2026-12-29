# The main story: acts 2 and 3

Sixteen steps from the Brennock terminal to the last night in front of the Line. Content for [quests.md](quests.md), [dialogue.md](dialogue.md) and [npc.md](npc.md). It follows [act1.md](act1.md). Dates, names and voices are in [story_bible.md](story_bible.md). IDs begin with `main.`, files are named `main_story` or lie in a folder `main`.

`make run ARGS="--sandbox=main_story"` opens a field with every place and person, a row for each region, so the story can be played without the regions.

## The steps

| Quest | From | The player |
| --- | --- | --- |
| `terminal` | arriving in Brennock | finds the bus terminal and Marguerite Osei |
| `rooftops` | `terminal` | takes the flight recorder from a crashed helicopter |
| `date` | `rooftops` | plays it to Wren, learns of Cauterize, and tells Osei |
| `ways` | `date` | hears of the Paper and Signal routes, and that proof is missing |
| `tunnel` | `ways` | powers the freight tunnel to The Stacks |
| `toll` | `tunnel` | pays Toll Brandt in fuel, or owes him a favour |
| `campus` | `toll` | finds the head count and the name of Dr. Solvay at Ostrander |
| `fuel` | `toll` | drains the Authority's fuel train. Nothing waits for it. |
| `north` | `campus` | opens the gate to Coldwater |
| `valley` | `north` | meets Ruth Lindqvist and gets a ribbon that the Choir respects |
| `choir` | `valley` | speaks with Mother Aurel, and breathes with the Choir or does not |
| `doctor` | `choir` | records Solvay's testimony |
| `road` | `doctor` | opens the logging road to the Buffer |
| `line` | `road` | meets Hale and Captain Reyes, and learns who Wren is |
| `wren` | `line` | finds Wren in the relay station and switches off the beacon |
| `way_out` | `wren` | chooses a route, readies it and sets out |

The finale of the chosen route comes after that. A route can be taken earlier, and then the rest of the story stays untold.

The quests `air_*` are hidden and only send a radio message at their moment. `ribbon` is hidden too: once the player has it, a Choir that would shoot on sight thinks better of them, until `road` is done.

## Pushing Cauterize back

| Action | Where | Days |
| --- | --- | --- |
| `main.fuel` | the fuel train | 2 |
| `main.reading` | Solvay sends a false reading, if the player lets him | 2 |
| `main.beacon` | the relay station | 2 |

Together that is six days. Harder modes allow fewer in all. With the open clock the same things happen, and the lines about days change.

## Flags for the routes and endings

| Flag | Set when |
| --- | --- |
| `main.paper_lead` | Sayre has explained Checkpoint 9 |
| `main.river_lead` | Brandt has talked of the river |
| `main.under_lead` | Lindqvist has talked of the mine |
| `main.air_lead` | Solvay has talked of Tanner Field |
| `main.aurel_offer` | Aurel has said that one can stay |
| `main.told_terminal`, `main.kept_quiet` | what the player advised Osei |
| `main.owes_brandt` | the player owes Brandt a favour, which nobody has called in yet |
| `main.choir_rite` | the player breathed with the Choir |
| `main.false_reading`, `main.solvay_hidden` | what Solvay did |
| `main.reyes_ally`, `main.reyes_looks_away` | what the player asked of Reyes |
| `main.knows_wren` | the player knows that Wren is an officer |
| `main.wren_ally`, `main.wren_speaks`, `main.wren_unforgiven` | how the talk with Wren ended. `wren_speaks` comes with `wren_ally`. |

| `act1.wren_promised`, `act1.wren_refused` | what the player answered at the board in Act 1 |
| `strand.refused` | the player turned down the seat, or hung up. Taking it ends the run. |
| `strand.sayre_confessed`, `strand.sayre_turned`, `strand.sayre_exposed` | what became of Sayre's letters |

Use the `*_lead` flags in `known_when` of a route. Every answer to Wren in person also sets `act1.wren_trust`, so nobody is shut out of the Signal route.

## What the decisions lead to

Every decision is heard of again before the end, and has a page in `content/endings/epilogue_people.json`. `test_consequences.gd` keeps it that way, so add a new decision there.

| Decision | Later |
| --- | --- |
| Osei tells the terminal | They practice the walk to the subway. Josie calls, Osei talks of it. |
| Osei keeps it quiet | It comes out after the campus (`main.terminal_found_out`), and Osei says what she thinks. |
| Solvay sends the reading | Trucks take him from the hall once the player has left Coldwater (`main.solvay_taken`). Aurel tells of it. |
| Solvay stays hidden | They search the wrong house, and he carries water. |
| Reyes speaks up, or looks away | Strand's order about rumors is met in two ways. |
| Wren is not forgiven | Wren keeps to the matter from then on. |
| The list goes to Sorrel | He reads it on the air (`buffer.list_aired`), and a guard of Post Kestrel is gone. |
| The list goes to Amsel | An inquiry, led by Strand. |
| The Deep Choir is silenced | Aurel speaks of it, and greets the player in another way. |

## Deputy Director Strand

`npc.main.strand` is only a voice. She speaks on the utility band the first night after the fuel train or the tape, and has orders for her officers after that. When the beacon goes dark, a telephone rings in Wren's room (`quest.main.telephone`, `side_spot.strand_telephone`). She offers one seat for the evidence. Saying yes twice leads to `ending.seat`, which is remembered but is no escape. Whoever refuses learns that Sayre writes to her, and can make him confess, tell Osei, or let him write lies. The lies remove Lieutenant Drost from Checkpoint 9. Sayre makes papers whatever happens, so the Paper route stays open.

## The condition `any_route`

`{"if": "any_route", "state": "chosen"}` is met when any route has got that far or further: `chosen`, `ready` or `underway`. So the story does not name the routes, and a new one needs no change here.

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

## Checks

- `tests/scenario/main_story`: a bot plays both acts on the field in the sandbox, once with each set of answers, and once through a save.
- `test_main_story_regions.gd` there plays the real regions: all four, from the first step in Brennock to the end of the Buffer, with the journeys between them. It also checks that no armed person notices the player where the story makes them stand still.
- `tests/unit/main_story`: every line fits on the screen, and every region that is in the game has the places and people above in a landmark or at a crossing. A region that does not exist yet is passed over.

## Known gaps

- While a region is not in the game, its crossing ends the run with `ending.main_pause`.
- Days of the outbreak are not days of the run. The run starts on day 41 of the outbreak, so papers and people of the Authority say day 70 where the player reads day 30.
- Nothing is spoken aloud, and nobody has played it through.
