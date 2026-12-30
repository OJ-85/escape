# Checks and tests

`tools/ci/run_all.sh` is the only entry point. `make test` and continuous integration both call it. It finds work by scanning folders, so a feature adds files and never edits the script or the workflow.

| Stage | What it runs | How a feature adds to it |
| --- | --- | --- |
| lint | `gdformat --check` and `gdlint` on `game/`, `tools/`, `tests/` | automatic |
| import | asset import, then loads every script and scene. Warnings are errors. | automatic |
| validate | `tools/<tool>/check.sh` and `tools/validate/check_<feature>.py` | add a file. Python checks use the standard library only. |
| unit | GUT tests in `tests/unit/<feature>/test_*.gd` | add a file |
| scenario | GUT tests in `tests/scenario/<feature>/test_*.gd`, at a fixed 60 frames per second, faster than real time | add a file |
| golden | screenshot cases in `tests/golden/<feature>/*.json` | add a file |
| export | Linux, Windows and browser release builds, a check that the pack kept its maps, and a start test of Linux and Windows on their own systems | runs on the main branch and in `make export-*` |
| nightly | `tools/<tool>/nightly.sh` | add a file |

Assets are imported on one thread (`editor/import/use_multiple_threads` in `project.godot`). Godot 4.8 sometimes crashes with "double free or corruption" when it imports text CSV files in parallel.

On GitHub, the long stages run on a machine of their own, and the job `checks` is green when all of them are. In a local run, lint and import run side by side first. The other stages then run side by side, so tests must not write outside `user://` and `build/`. Each stage gets its own `user://` folder under `build/home/`.

## Running less

```sh
make unit FEATURE=player                 # one stage, one feature
tools/ci/run_all.sh import unit          # several stages
```

After changing or adding a `class_name` script or an asset, run `make import` before running a single stage.

## Room for more scenarios

`tools/ci/scenario_parts.py` deals the folders of `tests/scenario/` over machines and runs by the seconds in `tools/ci/scenario_seconds.json`, so that all runs take about as long. A new folder counts as a minute until somebody measures it, so there is nothing to register. Each run prints its time at its end. When they come near 600 seconds, raise `MACHINES` there, the only setting. When they drift apart, run `make scenario` and then `tools/ci/scenario_parts.py measure`.

The unit tests are dealt over four runs side by side on one machine, those that lay out whole regions first. When a run comes near 600 seconds, raise `UNIT_RUNS` in `tools/ci/run_all.sh`. All unit tests must lie in a folder of their feature.

## Tests of speed

A scenario test that fails when something takes too long goes into a file called `timed_<name>.gd` instead of `test_<name>.gd`. These files run one after the other, once the other scenarios are done. Beside them, a busy machine would look like a slow game.

## Strictness

- Any engine or script error or warning in the log of the import stage fails it. In the unit and scenario stages, an unexpected error fails the test that raised it, even if every assertion passed. In a test, use `assert_push_error` or `assert_engine_error` for an error you expect.
- Untyped declarations do not compile. Give every variable, parameter, return value and loop variable a type.

## Golden screenshots

A case is `tests/golden/<feature>/<case>.json` with its baseline `<case>.png` beside it:

```json
{
  "scene": "res://tests/golden/player/idle.tscn",
  "size": [960, 540],
  "frames": 10,
  "tolerance": 0.005,
  "params": {"hour": 23}
}
```

Only `scene` is required. If the scene's root has a `golden_setup(params: Dictionary)` method, it is called before the frames run. `tolerance` is the share of pixels that may differ.

`make golden-update` writes new baselines. Look at every changed image before committing it. On failure, `build/golden/` holds a page per part, the actual image and a diff with changed pixels in red. Continuous integration attaches the whole `build/` folder to a failed run.

Scenes must be deterministic: seed all randomness and do not depend on real time. The cases are split over several runs, so a picture must not depend on the cases before it. `tests/golden/` is hidden from the Godot importer, so textures for a case belong in the feature's sandbox folder.
