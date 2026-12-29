# Contracts

The shared interfaces in `game/core/`. Features depend on these pages and never on each other's internals. They are frozen: a change goes through a small pull request of its own.

`game/example_feature/` uses every contract in about 100 lines. Copy its shape; [its page](../features/example_feature.md) walks through it.

| Page | Covers |
| --- | --- |
| [checks.md](checks.md) | Test stages, golden screenshots, adding a check |
| [naming.md](naming.md) | IDs, files, classes, groups, units |
| [layers.md](layers.md) | Height levels, physics, navigation and light layers |
| [input.md](input.md) | Input actions |
| [events.md](events.md) | Every shared signal |
| [components.md](components.md) | Health, hits, noise, light, interaction |
| [content.md](content.md) | Definitions, schemas, tuning values, text |
| [extensions.md](extensions.md) | Slots, services, replaceable scenes |
| [runtime.md](runtime.md) | Clock, randomness, flow, settings, autoloads |
| [saves.md](saves.md) | What is saved and how |
| [assets.md](assets.md) | Art and sound by ID, manifest, licences |
| [audio.md](audio.md) | Buses and the audio service |
| [map_blueprints.md](map_blueprints.md) | The text format of locations |
| [sandboxes.md](sandboxes.md) | Sandbox scenes |
| [debug.md](debug.md) | Console, commands, overlays |
