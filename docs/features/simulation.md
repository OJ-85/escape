# Simulation and screenshot report

Two ways to notice that the game has changed: numbers over many days, and pictures.

## Balance simulation

Plays many days of a seeded run headless, much faster than real time, and writes one CSV row for each day. The same seed always gives the same file, so two versions can be compared.

```sh
tools/sim/run.sh --days=100 --seed=1             # writes build/sim/seed_1.csv and prints a summary
tools/sim/run.sh --models=night_fight --skill=1  # one model, with a bot that blocks everything
```

| Option | Default | Meaning |
| --- | --- | --- |
| `--days`, `--seed` | 100, 1 | how long, and which run |
| `--skill` | 0.5 | chance of the bot to block an attack, from 0 to 1 |
| `--models` | all | names, with commas between them |
| `--sandbox` | `infected/yard` | the world to play in |
| `--out` | `build/sim/seed_<seed>.csv` | the file |

100 days take about half a minute. Every night, continuous integration plays 100 days on three seeds and prints the summaries in its log.

### Models

A model is one thing that is played and measured. Two exist:

| Model | Measures |
| --- | --- |
| `events` | how often each event of the game happens in a day |
| `night_fight` | a fight against one Husk or Sprinter at 23:00: won, seconds, health lost |

Add one as `tests/scenario/<feature>/sim_<name>.gd`. Nothing has to be registered.

```gdscript
extends SimModel

var _opened: int = 0

func on_hour(hour: int) -> void:
	if hour == 12:
		await simulation.bot.go_to(Vector2(200, 0))
		_opened += 1

func end_day() -> Dictionary[String, Variant]:
	return {"opened": _opened}
```

The column is then `<name>.opened`. The clock stands still during `on_hour`, so a model may play for as long as it needs. All models share one world: leave it as you found it, and draw randomness from `Rng.stream(&"simulation")`. Counts that are zero on every day are left out of the table.

## Screenshot report

How to add a case is in [checks.md](../contracts/checks.md). After `make golden`, open the pages `build/golden/index*.html`. They show the baseline, the new image and the difference side by side, failures first. The changed pixels are red, and the message says how many there are and where.

A failed check on GitHub has the same page in its `check-output` download.

Every run also checks itself: it draws a small scene with a correct shader and with a broken one, and fails if the difference is not noticed. A shader that does not compile fails the run by its error message.
