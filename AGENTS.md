# Instructions for Codex

Read [CLAUDE.md](CLAUDE.md) first. Its rules hold for every agent in this repository: what you may edit, frozen paths, types, tests and pull requests.

**Art work:** the backlog is [docs/art/backlog.md](docs/art/backlog.md). Before the first item, read [docs/art/README.md](docs/art/README.md), which says how pictures get into the game, and [docs/art/animation.md](docs/art/animation.md), which says how they have to move. Then:

1. Do the one item that you were given. If none was named, run `python3 tools/art/status.py next` and take the first it lists.
2. Edit only what the item owns, plus the standard paths in `CLAUDE.md`.
3. Look at every picture and film strip that you made, in the game, before you commit it. Passing checks do not say that something looks good.
4. Stop at an item marked **Gate** and show Olli the result. Nobody but Olli passes a gate.

**Machine:** `make setup` works on Linux x86_64 only. On Windows, work inside WSL2 with Ubuntu. Golden screenshots differ on other systems and graphics cards, so make them there or take them from the `build/` folder that a failed run on GitHub attaches.
