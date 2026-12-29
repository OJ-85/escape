# Act 1: the story of Millrace

Six days in Millrace: a voice on the radio, a house to hold, the people in the church, the first pin on the escape board, and the key that lies in the school. It is content for [quests.md](quests.md), [dialogue.md](dialogue.md) and [npc.md](npc.md). The hints that teach the controls are in [tutorial.md](tutorial.md).

Start a new game to play it, or stand among the people of the church with `make run ARGS="--sandbox=act1"`. `quest` in the console starts and finishes quests, and `route known signal` pins the first route.

## The main story

| Quest | From | The player |
| --- | --- | --- |
| `band` | the start | answers the radio in the depot, takes a torch, walks to Engine House 3 |
| `engine_house` | `band` | claims it and lives until morning |
| `hall` | the first dawn | finds the bell at Saint Brendan's and meets the Holdouts |
| `tower` | `hall` | splices the relay on the water tower, calls Wren from home, opens the board |
| `gym` | `tower` | asks Calloway about the key, finds Lyle Marsh on the school roof, breaks the den in the gym and gets the bridge key |
| `bridge` | `gym` | waits for the morning of day 6 and unlocks the gate |

All IDs begin with `quest.act1.`. Running ahead is fine: whatever can be done early uses `meet` with a condition, which also counts what already happened.

## The jobs

They pay reputation with the Holdouts and open once the church is known.

| Quest | For | Job | Pay |
| --- | --- | --- | --- |
| `job_food` | Ada Pruitt | four tins | wood, lockpicks |
| `job_clinic` | Noor Haddad | break the den below the clinic | respirator, suppressant |
| `job_shop` | Walter Dunn, after the clinic | claim his shop | UV lamp, batteries |
| `job_letters` | Ines Calloway | her bag from the station hall | firecrackers |

## Wren

`npc.act1.wren` is only a voice. Every radio set in Millrace reaches them. `dialogue.act1.wren` is the usual talk. `wren_first` and `wren_board` come before it at their moments. Messages in `on_air.json` play as subtitles: some belong to quests, and the quests `air_*` are hidden and only wait for a day and an hour to send one.

Wren is a signals officer of the Authority inside the Line, and nobody in Act 1 finds out. Lines may slip ("I have read that sentence", a door that locks from the outside), and Dunn hears that the signal comes from the east. Keep it at that until the reveal.

Answering "I trust you" at the board sets the flag `act1.wren_trust`.

## Story words added here

| Condition | True when |
| --- | --- |
| `region`: `region` | the player is in this region |
| `way_to`: `location`, `side` | the place lies mostly to the `north`, `east`, `south` or `west` of the player. Every run has its own map, so directions in a talk need it. |
| `hideout_claimed`, `hideout_powered`, `hideout_boarded`: `hideout` | it is ours, its generator runs, it has a barricade. The last one only knows doors near the player. |

| Effect | Does |
| --- | --- |
| `open_crossing`: `crossing`, `ending` | opens the way to the next region. While that region is not in the game, the run ends with the ending instead, because travelling there would leave a save that cannot be opened. |

The objective `open_board` waits until the player opens an escape board.

## Style

- No line is longer than two lines on the screen, and no answer longer than one. `tests/unit/act1` measures them with the real font.
- Short, plain, tired, and no speeches. How each person talks, and the rules for all text, are in [story_bible.md](story_bible.md).

## Known gaps

- `route.signal` is finished in Brennock, see [signal.md](signal.md).
- Nothing is spoken aloud.
- People have no portraits and wear the player's rig with a tint.
