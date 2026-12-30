# Steam and achievements

The game runs the same with and without Steam. Builds from this repository, the demo and the browser version know nothing of it; only `tools/release/steam/build.sh` makes a build with the Steam library and the game's number in it.

## The store

`SteamPlatform` takes the place of `PlatformService`, so everybody else keeps asking `Services.platform`. It finds the GodotSteam library by name, so nothing here needs it to compile. When the library, the number in `content/tuning/steam.json` or a running Steam is missing, every call answers as if there were no store.

- **Friends** see the day and the region, never the story: `PresenceService` and the texts `presence.*`.
- **Overlay:** opening it pauses the game.
- **Gamepads:** the game reads an ordinary gamepad, and Steam's own "Gamepad" template fits. `gamepad_name` finds the gamepad behind Steam Input, so the button pictures are right.
- **Keyboard on the screen:** on a Steam Deck it opens by itself when a `LineEdit` gets the focus while a gamepad is in use.

`-- --steam-app=480` tries a Steam build with Valve's test game. `FakeSteam` in `tests/unit/steam/` stands in for the library. It must have what `SteamPlatform.METHODS` lists.

## Achievements

One entry each in `content/achievements/`, with texts in `content/text/achievements.csv`.

| Field | Meaning |
| --- | --- |
| `on` | What it counts: `night` and `siege` lived through, `home`, `region`, `den`, `kill` (by the player), `fallen` (whatever killed it), `takedown`, `companion` brought home, `skill` (`force.10`), `craft`, `quest`, `viral`, `ending` |
| `only` | Which of them, as IDs or patterns such as `quest.side.*` |
| `count`, `distinct` | How many, and whether the same one counts twice |
| `when` | Story conditions that must hold too. Without `on` they alone decide, and are asked every two seconds. |
| `secret` | The store does not say how it is earned |

- `AchievementService` counts over all runs and keeps the record in `user://achievements.cfg`, one file for each Steam account. Every start tells Steam again what was earned, so nothing is lost offline.
- Runs from before there were achievements catch up when they are opened: dens, regions, quests and endings. Kills, nights and crafting start at zero.
- Sandboxes, tests, the smoke test and the benchmark earn nothing.
- **Never change an ID once it is published**, because it is the name at Steam.
- `tools/validate/check_steam.py` fails when content is added that "all dens", "every side story" or "100 infected" would miss.
- The demo has none, as Steam asks.

On a shared computer, a second Steam account has a record of its own but plays the same saves, and also gets the endings that were already reached.
