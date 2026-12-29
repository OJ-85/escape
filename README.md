# Escape

A top-down survival horror game about crossing a sealed, infected state and getting out before it is burned. Built with Godot 4.8.

- [Game plan](docs/plan.md): design, architecture, rules for parallel work, milestones and risks.
- [Backlog](docs/backlog.md): 57 build items with dependencies, owned paths and completion checks.
- [Contracts](docs/contracts/): the shared interfaces every feature builds on.
- [CLAUDE.md](CLAUDE.md): working rules for anyone, human or agent, who changes this repository.

## Getting started

You need Linux on x86_64 with `git`, `make`, `curl`, `unzip` and Python 3.11 or newer.

```sh
make setup            # installs the pinned engine and tools into .tools/, then imports assets
make test             # every check a pull request must pass
make run              # play
make export-linux     # release build in build/linux/ (downloads 1.3 GB of templates once)
make export-windows   # release build in build/windows/
make export-web       # browser build in build/web/, see docs/features/web.md
```

`make help` lists every target. On Windows or macOS, install Godot 4.8 stable yourself and open the project in it.

## Licences

Third-party material is listed in `assets/ledger/`. No licence is granted for the game itself.
