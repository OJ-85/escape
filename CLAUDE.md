# Working in this repository

Escape is a Godot 4.8 game in typed GDScript. Many threads work on it at once. These rules keep them from colliding.

## Before you write code

1. Read your item in `docs/backlog.md`, then `docs/contracts/README.md` and the pages it touches.
2. Look at `game/example_feature/`. It shows the whole pattern in one small feature.
3. Run `make setup`, then `make test`. Both must pass before you change anything.

## What you may edit

- Only the paths your backlog item owns, plus these for your own feature name:
  `tests/unit/<feature>/`, `tests/scenario/<feature>/`, `tests/golden/<feature>/`, `docs/features/<feature>.md`, `content/text/<feature>.csv`, `content/tuning/<feature>.json`, `content/noise/<feature>.json`, `content/settings/<feature>.json`, `content/extensions/*/<feature>.json`, `assets/ledger/<feature>.csv`, `assets/manifest/<feature>.json`, `tools/validate/check_<feature>.py`, `game/<feature>/sandbox/`.
- **Frozen paths:** `project.godot`, `export_presets.cfg`, `game/core/`, `addons/`, `.github/`, `tools/ci/`, `docs/contracts/`. If you need a change there, open a small pull request with only that change, merge it, then rebase your feature work on it.
- Add files, do not edit lists. If something seems to need a central list, look in `docs/contracts/extensions.md` for the slot that replaces it.

## How to write it

- Type everything. Warnings are errors.
- Depend on the contracts in `game/core/`, never on another feature's internals. If a dependency has not merged, build against the contract in your own sandbox.
- Prefix `class_name` with the feature or make it clearly unique, because class names are global.
- Player-facing text uses translation keys. Tunable numbers go in data files. Assets are referred to by ID, never by path.
- Randomness that affects play goes through `Rng.stream()`.
- Comments say why, not what.

## Pull requests

- Aim for under 800 changed lines, not counting generated files, vendored code and baselines.
- `make test` passes, and new logic has unit tests. Gameplay features also have a scenario test.
- Rebase on `main`, merge by squash once checks are green. Olli has given standing permission to merge.
- Never skip, weaken or delete a test to get green. Never accept a golden screenshot you have not looked at.
