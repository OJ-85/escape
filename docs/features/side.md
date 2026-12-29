# Side stories

Eighteen short stories that the player comes across. None is needed for anything else.

| Region | Story | Begins at |
| --- | --- | --- |
| Millrace | Room 12 | the class register in the school |
| | The insulin round | the dead driver in the strip mall |
| | Locker 31 | the dead man in the station |
| | Forty tins | Garrick Bell in the strip mall |
| Brennock | The last edition | the front page in the print works |
| | Check by pigeon | the pigeon in the cannery loft |
| | Unit Nine | the radio at the bridgehead |
| The Stacks | The man in the crane | the speaker in the container port |
| | Lot 88 | the frozen man in the cold store |
| | Signs for travellers | the chalk mark in the signal box |
| | One street of light | Osk Lindgren at the substation |
| Coldwater Valley | The queen | the hive book at the beekeeper's |
| | Twelve tags | the tally board at the mine |
| | Tower Four | the radio in the fire tower |
| | The long table | the table at the orchard |
| The Buffer | Dead letters | the mail sack in the convoy wreck |
| | Pen Six | the list at the quarantine pens |
| | White string | the peg at the treeline |

Look at them with `make run ARGS="--sandbox=side"`. Set `region_id` in the scene for another region.

## How they are made

- `content/quests/side/` holds the quests. Their objectives are of the type `meet` and wait for flags `side.<story>.<step>`.
- `content/side/` holds **side spots**: a thing to look into, or a person who lives there, at a `cell` of a location's street level. A thing opens its `dialogue` while its `when` is met. Its picture stays when the story is over.
- `content/dialogue/side/` holds what is said and found. Conversations start the quest and set the flags.
- The effect `side_reveal` writes the name of a location on the paper map, when somebody has told the player about it.
- `SideSystem.put` lays a usable thing into any location from code. The jobs use it.

## Rules

- Use landmarks only. Other places are drawn anew for every run, and may be missing.
- Nobody may live or speak in a location tagged `hideout`, or in the depot where the player wakes up. A unit test checks it.
- Make people `essential`, so that nobody can kill the end of a story.
- Every answer in a step that must lead on sets the flag of that step, or leaves the thing there for another try.

`tests/unit/side/` checks the first rule. `tests/scenario/side/` walks to every spot, and plays each story sixty times with random answers: every run must end, and every answer must have been possible at least once.
