# New art for Escape

How the pictures and the animation of the game are raised to the level of a game that is sold. The work is in [backlog.md](backlog.md), the rules for movement in [animation.md](animation.md).

| File | Holds |
| --- | --- |
| [backlog.md](backlog.md) | 80 items in four waves, each ready to hand to an agent |
| [animation.md](animation.md) | how characters are made and how good movement is judged |
| [assets.csv](assets.csv) | every picture: which item makes it, its size and its pivot. `existing` ones are replaced, `new` ones are missing today. |
| [clips.csv](clips.csv) | every animation of every body, with its length and whether the game has something for it today |

```bash
python3 tools/art/status.py             # how far each item is
python3 tools/art/status.py ART-33      # what an item still has to make
python3 tools/art/status.py next        # items that can start now
python3 tools/art/status.py --check     # the lists and the game agree
```

An item is finished when all of its rows are done and it is signed off in a file of its own, such as `docs/art/done/ART-33.md`: what was made, in which pull request, and what is left open. Gates are signed only after Olli's yes.

## What is wrong today

Looked at on 2026-12-30, main at 2313c7c.

- **Bodies are paper puppets.** A walker is two leg pictures, a torso, a head and two arms of two pieces, pushed about by 2 to 7 keys. Nothing turns, bends or gets shorter as it swings, so weight is missing.
- **Moves are borrowed.** Vault, jump, climb, mantle and grapple all play `shove`, and a takedown plays `attack_heavy`. Reloading, throwing, healing, searching, opening doors and sleeping show nothing.
- **Everybody dies the same way,** by one clip per body, and people who live in a place only stand in it.
- **Things do not move.** Doors, containers, generators and trees are single pictures.
- **Pictures are drawn by formulas.** They are clean and consistent, but surfaces look alike and lack the small accidents of painted art.
- **Shared pictures.** 98 items borrow the icon of another item. 60 perks and 9 mutations have no picture, 40 achievements borrow one, and nobody has a face in a conversation.

## Decided, do not reopen

- Olli approved the look on 2026-12-29: `tests/golden/art/street_day.png`, `street_night.png` and `street_close.png`. The new art is a better version of that look, not another one. The six rules in the [style guide](../style/README.md) stay.
- Olli decided on 2026-12-30 that everything stays generated and nothing is bought. So use no pictures, models, textures, brushes or motion recordings made by others, free ones included. Imitate no living artist and no other game.
- Seen straight from above, 128 pixels per metre, facing right. English only.
- The rules of play stay. Art changes no speed, reach, damage, timing or collision shape.

## Three ways to make a picture

| Way | For | Files go to |
| --- | --- | --- |
| **Painted:** Codex's image tool paints it, a script cuts and fits it | props, ground, icons, portraits, story pictures, plates, screens | `assets/generated/painted/` |
| **Rendered:** a body modelled and moved in Blender by a script, photographed from above | everything alive, doors, machines and vehicles with moving parts | `assets/generated/rendered/` |
| **Code:** shaders, particles and tweens in Godot | weather, water, fire, light, interface motion | `game/fx/`, the owner's folder |

The old way, `tools/artgen/`, goes on working until ART-92. **It checks every byte that it made,** so a picture must leave it to be replaced:

1. Remove the picture's decorator from `tools/artgen/artgen/generators/`, in the same pull request. One function often has several, such as `@icon` on a `@sprite`: remove only the one that you replace.
2. Run `make art`. It rewrites the old manifest and deletes the old files.
3. Add the new file under one of the folders above, with an entry under **the same ID** in `assets/manifest/painted_<item>.json` or `rendered_<item>.json`, `<item>` being such as `art_33`. Use `"origin": "generated"` and `"licence": "project"`. Keep `size` and `pivot` from [assets.csv](assets.csv).
4. Run `make import`, then `make validate`.

ART-03 and ART-04 build the scripts that do steps 3 and 4. An ID may be in one manifest only.

`tile.<region>.wall`, `floor` and `roof` in `millrace.json`, `stacks.json` and `worldgen.json` are second names for files of the old way. Give them a file of their own.

### With the image tool

It is part of the Codex app, command line and editor extension. OpenAI's pages do not list it for Codex cloud tasks (read on 2026-12-30), so run painted items on a computer. Pictures count towards the usage limits of the plan and use them up faster than text. For a big batch, OpenAI's pages suggest an API key, which costs money: ask Olli first.

- **Always give it references:** the reference sheet of ART-02, and an accepted neighbour of the same set. Paint a set in one session.
- Paint one thing per picture, at least twice as large as needed. Never enlarge.
- Ask for a transparent background, then check that the file has one. Otherwise paint on a flat colour that the thing does not have, and cut it out.
- **No light direction and no cast shadow** in anything that stands in the world. The game lights it. Icons, portraits and story pictures have their light painted in.
- No letters or logos in the picture. Text is set by the game, and signs get invented words by script.
- No real people, brands, uniforms or emblems. A medical cross is green or white, never red.
- Reject a picture that shows any side wall, a horizon, a tilted top or extra limbs. Try at most four times, then change the words or model it in Blender.

Begin every order with this, then name the thing:

> Orthographic view from exactly straight above, as on a map. No perspective, no visible sides, no horizon. Hand-painted 2D game sprite, muted and dirty, worn by weather and two months of abandonment. Dark uneven outline, readable at 45 pixels. Even, shadowless noon light. Centred, facing right, on a transparent background. No text.

### Recipes

Every new picture has an entry in `tools/artpaint/recipes/<item>.json` or a script in `tools/artrender/`, so that anybody can make it again: tool, date, order, references, cut and colour steps, and the SHA-256 of the result. Neither way gives the same bytes twice, so the check compares the committed file with its recorded hash. Keep the uncut painting in no commit. Final files only, and only once they are accepted, because the repository already holds over 300 MB of history.

## What every picture needs

- Colours from `tools/artgen/artgen/palette.py`, within the tolerance set by ART-03. Bone white, red and violet keep their meaning.
- Slopes (`_n`) for everything that is lit, and shine (`_s`) where something is wet, metal or glass. Slopes point the same way as today: compare with an old one under a moving lamp.
- It reads at normal zoom, at noon, at dusk, at night in the beam, and in grey memory.
- Neighbours look as if one hand had made them. Put it beside three accepted ones.
- An import file with mipmaps, and lossy storage over 100 KB as the style guide says.

## Pull requests

- One item is one or more pull requests. The limit of 800 lines does not count pictures, manifests, recipes and rendered data.
- Show a picture of before and after from the running game, and film strips for anything that moves.
- **Golden screenshots:** new art changes many. Update only those that show it, and look at each one. Merge pull requests one after the other: rebase, make the goldens again, merge.
- A new act 2 or 3 picture must stay out of the demo: see `LATER` in `tools/release/demo/content_cut.py`.
- Keep the browser version working: `make export-web`.
