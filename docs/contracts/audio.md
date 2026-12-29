# Audio

There are two separate things:

- **What the player hears:** `Services.audio`, by asset ID.
- **What characters hear:** `NoiseEmitter`, by noise ID from `content/noise/`. The radius is gameplay data.

An action that should do both calls both.

## Buses

| Bus | Sends to | For |
| --- | --- | --- |
| `Master` | - | has a limiter |
| `Music` | Master | music layers |
| `Ambience` | Master | wind, rooms, distant sounds |
| `Sfx` | Master | parent of all world sound |
| `World` | Sfx | sounds in clear hearing |
| `WorldMuffled` | Sfx | sounds behind walls or on another level, low-passed |
| `ReverbInterior`, `ReverbSewer`, `ReverbMine` | Sfx | sounds in those spaces |
| `Ui` | Master | interface |
| `Voice` | Master | radio and characters |

The volume settings `setting.audio.*` control the six buses `Master`, `Music`, `Sfx`, `Ambience`, `Ui` and `Voice`. The audio feature (A8) applies them.
