# People and the radio

People the player can speak with, who keep hours, and voices on the radio. Look at them with `make run ARGS="--sandbox=npc"`.

## Adding a person

Add an object to a file in `content/npcs/`, and `<character> spawn npc=<id>` to the map where they live.

```json
{"id": "npc.osei", "name_key": "act2.osei.name", "faction": "faction.holdouts", "essential": true,
 "barks": ["act2.osei.bark_1"],
 "schedule": [{"from": 7, "place": "terminal.gate"}, {"from": 21, "place": "terminal.fire"}, {"from": 2, "away": true}]}
```

| Field | Meaning |
| --- | --- |
| `schedule` | where to be from an hour on, until the next entry. A `place` is a `marker` on the map, see [quests.md](quests.md). Without one they are at home, their spawn marker. `away` takes them out of the world. An entry with `when` counts only while its conditions are met. |
| `barks` | said in turn when no conversation fits |
| `essential` | can be hurt but not killed |
| `rig`, `look`, `colour` | a rig from `content/rigs/`, the clothes it wears, `survivor` or `ferryman` for example, and a tint |

What they talk about is in [dialogue.md](dialogue.md). People of a hostile faction refuse to talk.

## How it works

- `NpcSystem` knows everyone on every map. A person comes into play with the part of the map they should be on, and leaves with it.
- They walk between places on one level and open doors, also locked ones. To change level, or to go away, they wait until the player is `unseen_m` away.
- Only the dead and the wounded are saved. The rest follows from the clock.
- `NpcSystem.current(tree)`: `find(npc_id)` for the person in play, `is_alive(npc_id)`, and `add(npc_id, spot)` for someone without a map. `StoryEvents.bus().npc_died` announces a death.
- The condition `npc_alive` takes an `npc`.

People do not defend themselves or run away. Human enemies are a feature of their own.

## Radio

- **A message** is a conversation of the mode `radio`. The effect `{"do": "radio", "dialogue": "dialogue.act1.warning"}` or `NpcRadio.current(tree).send(id)` plays it as subtitles while the game goes on. Messages wait for each other. One that was interrupted by loading a save starts over. `history` holds what was said.
- **A radio set** reaches one person: `marker id=<place> radio=<npc>` on a map, or the scene `game/npc/npc_radio_set.tscn`. It opens whatever that person would talk about now. Set `is_on` to false while it has no power.

## Tuning and debug

`content/tuning/npc.json`: walking, how far is out of sight, how long lines stay, and pauses on the radio.

`npc <id>` puts a person beside the player and `radio <dialogue>` sends a message.
