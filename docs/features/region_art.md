# Art of the later regions

Pictures that the regions Brennock, The Stacks, Coldwater Valley and The Buffer share the making of. The regions place them; how pictures are made is in the [style guide](../style/README.md).

| Pictures | Generator in `tools/artgen/artgen/generators/` |
| --- | --- |
| Roof furniture and street props of Brennock | `brennock_roofs.py` |
| Walls, floors and roofs of Brennock | `brennock_ground.py` |
| Dock, refinery and ground of The Stacks | `stacks_dock.py` |
| Posts of The Buffer, yards of Coldwater Valley | `posts_and_yards.py` |
| The Foreman: `sprite.infected.foreman_*` | `rigs_foreman.py` |
| The alpha of the Roost: `sprite.infected.roost_alpha_*` | `rigs_roost.py` |

- **The Roost alpha** is `rig.roost_alpha`, shown by `game/art/rig/roost_alpha_rig.tscn`. It has the parts and animations of `rig.nightjar` at one and a half times the size, and one more action, `cry` (0.9 s).
- **The Foreman** has only pictures here. `foreman_torso_open` replaces `foreman_torso` when his front plate gives way. Joints: arms and legs at (24, middle) pixels, the wrench is held at (68, 52).
- `sprite.brennock.weak_roof` has soft edges and lies on top of any roof. `uv_flood_on` is the lit version of `uv_flood`.

Sandboxes: `region_art/props` and `region_art/bosses`. There are no tuning values and no debug commands.
