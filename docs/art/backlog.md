# Art backlog

80 items that replace or raise all the art of Escape and give it animation at the level of a game that is sold. Written for Codex, usable by anybody. Read [README.md](README.md) and [animation.md](animation.md) first: what they say holds for every item and is not repeated here.

- **Order:** waves one after the other, each up to its gate. Inside a wave, items run side by side unless "Depends on" says otherwise.
- **If it has to be less:** priority 1 is what a buyer sees first, 2 makes the game whole, 3 is extra. Each gate is a good place to stop, because old and new art work side by side.
- **What exactly to draw** is not in the text but in [assets.csv](assets.csv) and [clips.csv](clips.csv). `python3 tools/art/status.py ART-33` prints the part of one item.
- **"What shows"** in "Owns" means: change how it looks, not how it plays.
- **Done** means in addition, for every item: its rows in the status list are done, `make test` passes, the pull request has pictures from the running game, and `docs/features/` says what changed for others.

## How to brief an agent

> Do item ART-33 of `docs/art/backlog.md` in this repository. Read `AGENTS.md` first and follow it. Work on a branch of your own, open a pull request with pictures from the running game, and stop there if something needs Olli.

## Overview

| ID | Item | Priority | Way | Depends on |
| --- | --- | --- | --- | --- |
| ART-01 | Photograph the game as it is | 1 | code | none |
| ART-02 | Reference sheets | 1 | painted | none |
| ART-03 | The way in for painted pictures | 1 | code | none |
| ART-04 | The way in for rendered bodies | 1 | code | none |
| ART-05 | Bodies made of frames in the game | 1 | code | ART-04 |
| ART-06 | Film strips and measures of movement | 1 | code | none |
| ART-07 | Gate: the proof | 1 | all | ART-01 to ART-06 |
| ART-10 | The player: body and moving | 1 | rendered | ART-07 |
| ART-11 | The player: melee | 1 | rendered | ART-10 |
| ART-12 | The player: guns and throwing | 1 | rendered | ART-10 |
| ART-13 | The player: climbing and parkour | 1 | rendered | ART-10 |
| ART-14 | The player: everything else hands do | 1 | rendered | ART-10 |
| ART-15 | Takedowns and grips | 1 | rendered | ART-10, ART-16, ART-17, ART-18, ART-21 |
| ART-16 | The Husk | 1 | rendered | ART-07 |
| ART-17 | The Sprinter | 1 | rendered | ART-07 |
| ART-18 | The Crawler | 1 | rendered | ART-07 |
| ART-19 | The Shrieker | 1 | rendered | ART-07 |
| ART-20 | The Den Mother | 1 | rendered | ART-16 |
| ART-21 | People who fight | 1 | rendered | ART-07 |
| ART-22 | People who survive: clothes | 1 | rendered | ART-21 |
| ART-23 | People who live somewhere | 1 | rendered | ART-21 |
| ART-24 | Wounds and the dead | 1 | rendered | ART-16, ART-17, ART-21 |
| ART-30 | Shared ground, floors, walls and roofs | 1 | painted | ART-07 |
| ART-31 | Where grounds meet | 1 | code | ART-30 |
| ART-32 | Millrace: ground and landmarks | 1 | painted | ART-30 |
| ART-33 | Things on the street | 1 | painted | ART-07 |
| ART-34 | Things in homes | 1 | painted | ART-07 |
| ART-35 | Things in public buildings | 1 | painted | ART-07 |
| ART-36 | Doors, windows, containers and ladders that move | 1 | rendered | ART-07 |
| ART-37 | The hideout at work | 1 | rendered | ART-07 |
| ART-38 | Dens | 1 | rendered | ART-07 |
| ART-39 | Marks, traces and the dead of long ago | 1 | painted | ART-07 |
| ART-40 | A world that moves | 1 | code | ART-33 |
| ART-41 | Blows, blood and shots | 1 | code | ART-24 |
| ART-42 | Fire, explosions, smoke, gas and acid | 1 | code | ART-41 |
| ART-43 | Weather and water | 1 | code | ART-31 |
| ART-44 | Light and color | 1 | code | ART-30, ART-33 |
| ART-45 | The look of the infection | 1 | code | ART-10 |
| ART-50 | Interface: skin and motion | 1 | code | ART-07 |
| ART-51 | The display in play | 1 | code | ART-50 |
| ART-52 | Item icons | 1 | painted | ART-07 |
| ART-53 | An icon for each item | 1 | painted | ART-52 |
| ART-54 | Weapons in the hand | 1 | painted | ART-07 |
| ART-55 | Skills, mutations and sides | 2 | painted | ART-50 |
| ART-56 | Main menu, loading, death | 1 | painted | ART-07 |
| ART-57 | Faces for the first act | 1 | painted | ART-02, ART-50 |
| ART-58 | Map, journal, board and locks | 2 | painted | ART-50 |
| ART-59 | Gate: the first act | 1 | all | ART-10 to ART-24, ART-30 to ART-45, ART-50 to ART-54, ART-56, ART-57 |
| ART-60 | Lurker and Spitter | 2 | rendered | ART-59 |
| ART-61 | Bloater and Brute | 2 | rendered | ART-59 |
| ART-62 | Nightjar and the alpha of the Roost | 2 | rendered | ART-59 |
| ART-63 | Caller and Cantor | 2 | rendered | ART-59 |
| ART-64 | The Drift | 2 | code | ART-16, ART-59 |
| ART-65 | The Foreman | 2 | rendered | ART-59 |
| ART-66 | The Deep Choir | 2 | rendered | ART-63 |
| ART-67 | Machines of the Authority, and Gavel | 2 | rendered | ART-59 |
| ART-68 | Named people and companions | 2 | rendered | ART-22, ART-23, ART-59 |
| ART-69 | Faces for everybody else | 2 | painted | ART-57, ART-59 |
| ART-70 | Brennock: ground, buildings and things | 2 | painted | ART-30, ART-31, ART-59 |
| ART-71 | The Stacks: ground, buildings and things | 2 | painted | ART-30, ART-31, ART-59 |
| ART-72 | Coldwater Valley: ground, buildings and things | 2 | painted | ART-30, ART-31, ART-59 |
| ART-73 | The Buffer: ground, buildings and things | 2 | painted | ART-30, ART-31, ART-59 |
| ART-74 | The way out: Under | 2 | rendered | ART-72 |
| ART-75 | The way out: River | 2 | rendered | ART-43, ART-71 |
| ART-76 | The ways out: Paper and Signal | 2 | painted | ART-21, ART-58 |
| ART-77 | The way out: Air | 2 | rendered | ART-72 |
| ART-78 | Dangerous machines and places | 2 | rendered | ART-59 |
| ART-79 | What the player wears | 3 | rendered | ART-10, ART-53, ART-59 |
| ART-80 | Story pictures that move | 2 | painted | ART-02, ART-59 |
| ART-81 | Scenes at the turning points | 2 | code | ART-20, ART-62, ART-65 to ART-67, ART-80 |
| ART-82 | Gate: the whole game | 2 | all | ART-60 to ART-81 |
| ART-85 | Pictures for achievements | 2 | painted | ART-55 |
| ART-86 | Plates for the field guide | 3 | painted | ART-82 |
| ART-87 | Icon, title and store pictures | 2 | painted | ART-82 |
| ART-88 | Trailer and screenshots | 2 | code | ART-87 |
| ART-89 | One hand | 1 | all | ART-82 |
| ART-90 | Speed and size | 1 | code | ART-82 |
| ART-91 | Can everybody read it | 1 | all | ART-82 |
| ART-92 | Close the old way | 2 | code | ART-89, ART-90 |
| ART-93 | Gate: ready to sell | 1 | all | ART-85, ART-87 to ART-92 |

## Wave 0: tools and proof

Do these in order of their numbers, except that ART-01 and ART-02 can run side by side, and so can ART-03, ART-04 and ART-06. Nothing else starts before ART-07 is passed: it decides whether the rest is worth doing this way.

### ART-01 · Photograph the game as it is

- **Priority:** 1. **Way:** code. **Depends on:** none
- **Owns:** `tools/art/capture/`
- **Make:**
  - A script that takes the same pictures of the running game each time: for each region five places at noon, dusk and night with the torch, all bodies in a row, all props of a set, the inventory, a conversation, the main menu. Model: `tools/release/demo/capture/`. Turn the render loop off except for the last frames, or it is slow.
  - A page with two sets side by side, and the average brightness and share of near-black pixels of each picture.
- **Done when:**
  - One command makes a set in under ten minutes without a graphics card, and two runs give the same pictures.
  - The set of today is kept as a release file or outside of git, not committed.

### ART-02 · Reference sheets

- **Priority:** 1. **Way:** painted. **Depends on:** none
- **Owns:** `docs/art/reference/`
- **Make:**
  - One sheet for materials: rust, wet asphalt, old paint, cloth, skin, bone growth, wood, glass, each with its colours from the palette.
  - One sheet for each group of props (street, home, public, each region) with three finished examples.
  - Turnarounds from above, front and side of the player, the Husk, the Sprinter, the Den Mother, a survivor, a trooper, a scavenger, a Ferryman and an acolyte. They keep today's outlines and colours, see `docs/style/sheets/`. The other bodies get theirs in their own items.
  - A page that says how named people look. Read [story_bible.md](../features/story_bible.md) and what the dialogues say about them first, and write down everything you invent.
- **Done when:**
  - The sheets match the three approved pictures when laid beside them.
  - Olli has seen them, together with ART-07.

### ART-03 · The way in for painted pictures

- **Priority:** 1. **Way:** code. **Depends on:** none
- **Owns:** `tools/artpaint/`, `tools/validate/check_art_paint.py`, then `docs/contracts/assets.md` in a pull request of its own
- **Make:**
  - From a painting and a recipe to finished files: cut out, clean the edge, scale down, pull colours to the palette, dark outline and soft contact shadow as `Canvas.finish` makes them, slopes and shine, `.tres`, `.import`, manifest.
  - For ground: make it repeat without a seam, and even out large light and dark patches.
  - For icons, portraits and pictures: crop and scale only.
  - A check: every painted file has a recipe and the recorded hash, has true transparency, keeps its size and pivot, and uses the reserved colours only where the recipe allows it.
  - A page in the contract that names the two new folders and says how a picture leaves `tools/artgen/`.
- **Done when:**
  - Three props, one ground and one icon go through from painting to game with one command each.
  - A lamp moving round a prop lights it from the right side, compared with an old one.
  - `make validate` fails on a changed file, a missing recipe and an opaque background.

### ART-04 · The way in for rendered bodies

- **Priority:** 1. **Way:** code. **Depends on:** none
- **Owns:** `tools/artrender/`, `tools/validate/check_art_render.py`
- **Make:**
  - An environment of its own with a pinned `bpy`, like `tools/artgen/run.sh`. It must not become part of `make setup` or of the checks on GitHub.
  - Building blocks in Python: a body from volumes with skin, clothes as separate shells, hair, hands with fingers, a skeleton, painted textures laid on from ART-02, key poses with curves, and springs for what hangs.
  - A camera straight above, 128 pixels per metre. Per layer it takes colour without light, slopes and shine, adds the outline of the house style, cuts empty borders and packs sheets with a margin that survives mipmaps.
  - It writes the sheet, the manifest, and `frames` and `clips` with sockets for `content/rigs/`.
  - Props with moving parts use the same way: doors, a generator, a turret.
- **Done when:**
  - A test body with a walk and a blow comes out of one command on a machine without a display.
  - Rendering one clip again changes nothing else.
  - The check compares recorded hashes and does not need Blender.

### ART-05 · Bodies made of frames in the game

- **Priority:** 1. **Way:** code. **Depends on:** ART-04
- **Owns:** `game/art/rig/`, `content/rigs/_schema/`, `tests/unit/art/`, `tests/scenario/art/`
- **Make:**
  - `ArtRig` shows sheets when a rig has `frames`, and the old parts otherwise, behind the calls that [animation.md](animation.md) lists.
  - Layers, sockets, looks and builds, blending from clip to clip, starts and stops, paired clips, and a different clip for a hit or a death from the front, from behind and from a blast.
  - Loading by region, and half-size sheets for the browser. Choose the storage of the pictures by measuring size and memory: lossy files are small on disk and large in memory.
  - `check_swings.py` reads the strike of both kinds.
- **Done when:**
  - The test body of ART-04 walks, aims, strikes and dies in `art/rigs` beside a puppet.
  - All tests of combat, stealth, humans and companions pass without a change.
  - 150 frame bodies cost no more than 150 puppets.

### ART-06 · Film strips and measures of movement

- **Priority:** 1. **Way:** code. **Depends on:** none
- **Owns:** `tools/art/motion/`, `game/art/sandbox/`
- **Make:**
  - For a rig and a clip: a strip of all frames, a picture with the paths of hands, feet and head, a short film at full and quarter speed, and a black outline at 45 pixels.
  - The measures of the first five rules in [animation.md](animation.md), also for the change from each clip to those that can follow it.
  - A sandbox where any body plays any clip at any speed, under a lamp that moves.
- **Done when:**
  - It runs on today's puppets and finds their known faults: feet that slide at walking speed, borrowed clips.
  - A strip can be judged in one look, without starting the game.

### ART-07 · Gate: the proof

- **Priority:** 1. **Way:** all. **Depends on:** ART-01 to ART-06
- **Owns:** what its parts own
- **Make:**
  - The player with `idle`, `walk`, `run`, `aim`, `attack_light`, `stagger` and `dead`, and the Husk with `idle`, `walk`, `chase`, `attack`, `stagger`, `dead` and `dead_back` in two sets of clothes. All through ART-04 and ART-05.
  - Ten painted things on one street in Millrace: asphalt, grass, concrete, the red sedan, a dumpster, a lamp post, a pine, a mailbox, a wooden fence, trash bags. Six item icons and one portrait.
  - A film of 30 seconds: walk down the street at dusk, torch on, fight three Husks. The same with the old art.
  - Measured: memory, download, frame time and loading, and from them the numbers for all 572 clips. Correct the limits in [animation.md](animation.md), and cut the list if it does not fit.
  - How many pictures and how much of the plan's usage it took, so that Olli knows what the rest will use.
- **Done when:**
  - **Olli has compared old and new and said yes to the look, the movement and the size.** If the rendered bodies fail, take the fallback in [animation.md](animation.md) and repeat this gate.

## Wave 1: the first act

Everything that the demo shows: the player, Millrace, its infected and people, the interface. After the gate ART-59 the demo can be sold as finished, even if nothing else is done.

### ART-10 · The player: body and moving

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `content/rigs/player.json`, `tools/artrender/player/`, `game/player/player_look.gd`
- **Make:**
  - The body: ochre jacket, yellow helmet with lamp, pack with the coil of cable, work gloves, tool belt. The only warm figure in any light.
  - All moving clips. Steps begin, stop and turn. Tired and hurt change how the player stands. The dodge is a real roll in the direction of travel.
- **Done when:**
  - The run reads as a run in a black outline.
  - Changing direction at full speed never pops.
  - The player is found within a second in every picture of ART-01.

### ART-11 · The player: melee

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-10
- **Owns:** `content/rigs/player.json`, `tools/artrender/player/`, `content/tuning/combat.json` (`traits.swings` only), `game/player/player_look.gd`
- **Make:**
  - Every blow for each family of weapons: knife, club, axe, hammer, spear. Hips and feet take part.
  - Block, the guard giving way, parry, and losing balance after a heavy miss.
  - A weapon trail that follows the socket, short and faint.
- **Done when:**
  - Each family can be told from the outline alone.
  - No damage, reach or time has changed, and `check_swings.py` passes.

### ART-12 · The player: guns and throwing

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-10
- **Owns:** `content/rigs/player.json`, `tools/artrender/player/`, `game/weapons/` (what shows, not the rules)
- **Make:**
  - Aiming, firing and loading for the five guns, the shotgun shell by shell, the crossbow with the foot in the stirrup. Clearing a jam. Striking with a gun.
  - Recoil runs through the arms into the shoulders. Slides, pumps, bolts and strings of the gun pictures move.
  - Drawing back and throwing. The thing thrown is in the hand and leaves it on the strike frame.
- **Done when:**
  - Loading ends with the sound and the round in the display.
  - A reload that is broken off leaves no hand in the air.

### ART-13 · The player: climbing and parkour

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-10
- **Owns:** `content/rigs/player.json`, `tools/artrender/player/`, `game/traversal/traversal_component.gd` (`POSES`), `game/traversal/` drawing
- **Make:**
  - A clip of its own for every move in [traversal.md](../features/traversal.md). Today five of them play `shove`.
  - Height is told by size, shadow and pose together: the shadow leaves the body and comes back.
  - Dust, scraped paint and loose tiles where hands and feet land.
- **Done when:**
  - A run over the roofs in `traversal/roof_course` flows, with no still body in the air.
  - The landing is on the frame at which control comes back.

### ART-14 · The player: everything else hands do

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-10
- **Owns:** `content/rigs/player.json`, `tools/artrender/player/`, `game/player/player_look.gd`, small calls in `game/items/`, `game/loot/`, `game/hideout/`, `game/crafting/`, `game/viral/`
- **Make:**
  - Picking up, doors, searching, locks, boards, bench, bandage, needle, food, radio, reading, sleeping, sitting, steering, limping, coughing, turning, dying.
  - The thing used is in the hand.
  - Clips are cut to the seconds that the game takes.
- **Done when:**
  - Nothing that takes longer than half a second leaves the player standing still.
  - Whatever breaks off an action breaks off its clip.

### ART-15 · Takedowns and grips

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-10, ART-16, ART-17, ART-18, ART-21
- **Owns:** `tools/artrender/paired/`, `game/stealth/stealth_takedown.gd` (what shows)
- **Make:**
  - Killing from behind with and without a blade, a sleeper, and a drop from a roof. Both bodies in one scene, for the Husk, the Sprinter and people.
  - A Crawler that holds on, and breaking free.
  - Helping a companion up.
- **Done when:**
  - The two bodies touch where they should at any angle, and take their places without a jump.
  - Letting go halfway works for both.

### ART-16 · The Husk

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `content/rigs/husk.json`, `tools/artrender/husk/`, `game/art/rig/art_rig_wardrobe.gd`
- **Make:**
  - The body, six sets of clothes, five heads, three legs, as today and mixed as today. Two more sets of clothes for Millrace.
  - Two walks, two attacks, three deaths, feeding, reaching through gaps, crawling, one arm hanging, burning.
- **Done when:**
  - Thirty in a row look like thirty people, and never step in time.
  - In the beam at seven metres the hands and the pale face are the first things seen.

### ART-17 · The Sprinter

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `content/rigs/sprinter.json`, `tools/artrender/sprinter/`
- **Make:**
  - The body, four sets of clothes, three heads, two legs.
  - A run that keeps falling forward, a skid when it overshoots, a leap, a vault.
- **Done when:**
  - It is told from a Husk by its movement alone, as a black outline.

### ART-18 · The Crawler

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `content/rigs/crawler.json`, `tools/artrender/crawler/`
- **Make:**
  - Hidden under a car with only the fingers out, the grab, the grip, being thrown off. Legs trail.
- **Done when:**
  - The grab is a shock and still fair: the fingers move first.

### ART-19 · The Shrieker

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `content/rigs/shrieker.json`, `tools/artrender/shrieker/`, `game/infected/types/shrieker/scream_mark.gd`
- **Make:**
  - Breath and scream: the ribs open like a fan. Backing away. The rings of the scream drawn as moving air.
- **Done when:**
  - The breath can be seen from the edge of the screen in time to stop it.

### ART-20 · The Den Mother

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-16
- **Owns:** `content/rigs/den_mother.json`, `tools/artrender/den_mother/`, `game/bosses/den_mother/` (what shows)
- **Make:**
  - The best body in the game: grown into the gym, wet, with faces in the bone. Damage shows in thirds.
  - Waking, the charge, the wall, the light that burns her, breakers smashed, wiring torn out, opened, and a death that takes its time.
  - Her brood leaving the growths. The brood keeps the Husk's sheet with a look of its own.
- **Done when:**
  - Each phase can be told without the bar.
  - The scripted fight in `tests/scenario/den_mother/` wins as often as before.

### ART-21 · People who fight

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `content/rigs/human.json`, `tools/artrender/human/`, `game/humans/human_rig.gd`
- **Make:**
  - One skeleton, and as bodies: trooper, scavenger, gunman, Ferryman, acolyte. Men and women in each.
  - Patrol, cover, signs to the squad, loading, calling, giving up, running away.
- **Done when:**
  - Side and weapon can be told at a glance at night.
  - They move unlike the infected at any distance.

### ART-22 · People who survive: clothes

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-21
- **Owns:** `tools/artrender/people/`, `content/npcs/` (`look` and `colour` only)
- **Make:**
  - 52 people wear the same clothes in another tint today. Make twelve sets: nurse, mechanic, runner, custodian, clerk, church lady, farmer, office worker, teacher, traveler, child-sized teenager, old person. With heads, hats, bags, aprons.
  - Give every person of Millrace a set, and the others the nearest one until ART-68.
- **Done when:**
  - No two people in one place look alike.
  - `check_region_art.py` passes.

### ART-23 · People who live somewhere

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-21
- **Owns:** `tools/artrender/human/`, `game/npc/`, `content/npcs/`
- **Make:**
  - Talking, listening, sitting, sleeping, working, cooking, sweeping, carrying, tending, fishing, grieving and the rest of the list.
  - A person has a daily occupation in its definition, tied to a thing on the map where there is one.
  - In a conversation both turn, gesture and listen.
- **Done when:**
  - In every place with people, somebody is doing something, and stops when spoken to.
  - The hideout is alive in the evening.

### ART-24 · Wounds and the dead

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-16, ART-17, ART-21
- **Owns:** `tools/artrender/wounds/`, `game/combat/` (what shows), `game/infected/infected.gd` (which death)
- **Make:**
  - Blood on the body where it was hit, broken arms that hang, legs that no longer carry.
  - Deaths chosen by direction, weapon and force. Bodies lie across walls and furniture without cutting into them, as far as that can be told from above.
  - The dead stay as one cheap picture, darken, and can be walked over.
- **Done when:**
  - Ten kills in a row show at least five deaths.
  - The setting for less blood, if there is one by then, covers it. Do not add one here.

### ART-30 · Shared ground, floors, walls and roofs

- **Priority:** 1. **Way:** painted. **Depends on:** ART-07
- **Owns:** `tools/artpaint/recipes/art_30.json`
- **Make:**
  - All `tile.world.*`, and the three of `tile.worldgen.*`. Each with two to three variants that join at every edge.
  - Walls show a worn top edge and what they are made of.
- **Done when:**
  - No repeat can be seen on a parking lot of 30 by 17 metres.
  - Bodies and things stand out from every ground by brightness.

### ART-31 · Where grounds meet

- **Priority:** 1. **Way:** code. **Depends on:** ART-30
- **Owns:** `game/worldgen/region_ground*`, `game/world/map_tiles.gd`, `tools/artpaint/recipes/art_31.json`
- **Make:**
  - Choose variants by place, so that the same seed gives the same ground.
  - Painted edges between grass, dirt, gravel, asphalt, slabs, water and floors: tufts, broken curbs, washed-out soil, puddled gutters.
  - Large faint patches of wear over several tiles.
- **Done when:**
  - No straight seam between natural grounds.
  - Loading a region takes no longer than 0.3 seconds more.

### ART-32 · Millrace: ground and landmarks

- **Priority:** 1. **Way:** painted. **Depends on:** ART-30
- **Owns:** `tools/artpaint/recipes/art_32.json`, `content/locations/millrace/` (art only)
- **Make:**
  - Ground, walls, floors, roofs, hedges, water, graves, pews and the pump of the region.
  - A mark of its own for each of its big places: school, clinic, station, church, plaza, bridge.
- **Done when:**
  - A picture of a place says which one it is.

### ART-33 · Things on the street

- **Priority:** 1. **Way:** painted. **Depends on:** ART-07
- **Owns:** `tools/artpaint/recipes/art_33.json`
- **Make:**
  - Cars, truck, bus, ambulance, train car, bins, barriers, fences, lamps, playground, roof machines. Cars in four colors and two states each.
  - Vehicles that light up or shake are rendered by ART-40.
- **Done when:**
  - Low cover, high cover and no cover look different.

### ART-34 · Things in homes

- **Priority:** 1. **Way:** painted. **Depends on:** ART-07
- **Owns:** `tools/artpaint/recipes/art_34.json`
- **Make:**
  - Beds, sofas, kitchen, bath, shelves, rugs, television. Lived in, then left in a hurry.
  - Two variants for what stands in most rooms.
- **Done when:**
  - A room tells who lived there.

### ART-35 · Things in public buildings

- **Priority:** 1. **Way:** painted. **Depends on:** ART-07
- **Owns:** `tools/artpaint/recipes/art_35.json`
- **Make:**
  - School, shop, clinic, station and gym.
  - Stacked, tipped and looted variants for shelves, desks and beds.
- **Done when:**
  - Two classrooms differ.

### ART-36 · Doors, windows, containers and ladders that move

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `tools/artrender/things/`, `game/world/things/`, `game/hideout/hideout_barricade.gd` (what shows)
- **Make:**
  - Doors swing with weight, shake when beaten, crack in three steps and burst from the side that was hit. Metal ones ring and dent.
  - Windows break into glass that stays. Boards go up one by one and split one by one.
  - Lids, drawers and doors of containers open, and an emptied one looks emptied. Hatches and ladders.
- **Done when:**
  - What can be opened, what is locked and what is empty can be told without a prompt.
  - Collision and sight change at the same moment as before.

### ART-37 · The hideout at work

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `tools/artrender/hideout/`, `game/hideout/`, `game/crafting/crafting_bench.gd` (what shows)
- **Make:**
  - Generator that shakes and smokes, ultraviolet lamps that warm up, stove with a flame, radio with a dial that glows, bench, bed, stash, board on the wall.
  - Traps set, sprung and spent, with something in them.
- **Done when:**
  - Power, no power and nearly no fuel can be seen from the room.

### ART-38 · Dens

- **Priority:** 1. **Way:** rendered. **Depends on:** ART-07
- **Owns:** `tools/artrender/dens/`, `game/dens/` (what shows)
- **Make:**
  - Growth that breathes, spreads and pulls back from light. Threads that tremble at a step. Bloom that opens and is picked.
  - The heart beats with its sound, bleeds when hit and dies.
  - Breakers, lamps, shafts, plugs and dens' own things.
- **Done when:**
  - A den feels alive with nobody in it.
  - Calm lights in the settings calm it too.

### ART-39 · Marks, traces and the dead of long ago

- **Priority:** 1. **Way:** painted. **Depends on:** ART-07
- **Owns:** `tools/artpaint/recipes/art_39.json`
- **Make:**
  - Blood fresh and dried, drag marks, hands on doors, claw marks, nests, belongings, bodies. Road paint, drains, leaves, papers, rubble.
  - Four variants of what appears most. A few small scenes made of them that tell what happened.
- **Done when:**
  - Blood on grass, wood and tiles looks right on each.

### ART-40 · A world that moves

- **Priority:** 1. **Way:** code. **Depends on:** ART-33
- **Owns:** `game/fx/life/` (new), `tools/artpaint/recipes/art_40.json`
- **Make:**
  - Trees, bushes, hedges, logs and rocks painted anew. Crowns sway in the wind of the weather, higher parts more, and bushes part for bodies.
  - Laundry, flags, papers, leaves, dust in beams, insects at lamps, crows that fly up, rats that leave.
  - Lamps that flicker, televisions, vending machines, traffic lights, hazard lights, fans.
- **Done when:**
  - Ten seconds without touching anything are never a still picture, by day or by night.
  - It costs under half a millisecond a frame and stops out of sight.
  - Birds and rats make no false noise for the player to hunt.

### ART-41 · Blows, blood and shots

- **Priority:** 1. **Way:** code. **Depends on:** ART-24
- **Owns:** `game/art/effects/`, `content/effects/`, `game/weapons/weapon_tracer.gd`, `tools/artpaint/recipes/art_41.json`
- **Make:**
  - Frame-painted impacts for flesh, bone, wood, metal, glass, stone, earth and water, chosen by what was hit.
  - Blood that flies along the blow and lands as marks. Parry, block and stagger that can be told apart.
  - Muzzle flash, smoke, shells and holes for each gun.
- **Done when:**
  - A hit reads with the sound off, and in a crowd one sees who was hit.
  - The fewer-flashes setting holds.

### ART-42 · Fire, explosions, smoke, gas and acid

- **Priority:** 1. **Way:** code. **Depends on:** ART-41
- **Owns:** `game/fx/fire/` (new), `game/infected/types/shared/`, `game/weapons/weapon_zone.gd` (what shows)
- **Make:**
  - Fire that spreads, lights its surroundings and leaves char. Bomb, pipe bomb, petrol, flare and ultraviolet flare.
  - Gas that rolls round corners. Acid that eats and smokes. Smoke in layers.
- **Done when:**
  - The edge of the danger is where the damage begins.
  - It holds 60 frames per second with three fires on screen.

### ART-43 · Weather and water

- **Priority:** 1. **Way:** code. **Depends on:** ART-31
- **Owns:** `game/fx/weather/`, `game/dens/den_water.gd`
- **Make:**
  - Rain that hits, runs and drips from edges, wet ground, puddles that mirror lamps, fog in depth, ash that settles, wind that is seen, lightning.
  - Rivers with current, foam at the banks and things that float.
- **Done when:**
  - Every weather can be told from one still picture and still shows an enemy at the same distance as before.

### ART-44 · Light and color

- **Priority:** 1. **Way:** code. **Depends on:** ART-30, ART-33
- **Owns:** `game/fx/lighting/`, `game/fx/post/`, `content/tuning/art.json`, `tools/artpaint/recipes/art_44.json`
- **Make:**
  - Light shapes with character: torch with a dirty lens, window crosses, blinds, a bulb in a cage, headlights, blue-red sirens.
  - Beams in fog and dust. Contact shadows under all bodies and things. Lamps come on one by one at dusk.
  - Grades for each region and hour tuned to the new art, measured with ART-01.
- **Done when:**
  - Average brightness stays within 10% of today at every hour, so that stealth and sight feel the same.
  - No more than 12 lights with shadows.

### ART-45 · The look of the infection

- **Priority:** 1. **Way:** code. **Depends on:** ART-10
- **Owns:** `game/viral/ui/`, `game/viral/viral_phantom.gd`, `tools/artrender/player/`
- **Make:**
  - The five states on the screen: veins that grow in from the edge, colors that leave, a pulse.
  - The player's own body changes: gloves, then bare hands with bone, a hood drawn over.
  - Phantoms that move almost right.
- **Done when:**
  - The state can be told without the display, and the screen stays readable at the worst one.

### ART-50 · Interface: skin and motion

- **Priority:** 1. **Way:** code. **Depends on:** ART-07
- **Owns:** `game/ui/theme/`, `game/ui/widgets/`, `game/ui/ui_screen.gd`, `tools/artpaint/recipes/art_50.json`
- **Make:**
  - Panels, buttons, tabs, slots, bars and scroll bars with a material: stamped tin, taped paper, painted steel. Quiet enough for long texts.
  - Screens open and close in under 0.2 seconds, the focus slides, numbers count, warnings knock.
  - Button pictures for keyboard, Xbox, PlayStation and Steam Deck. A mouse pointer.
- **Done when:**
  - All golden pictures of the interface still read at 1280 x 800 and at 140%.
  - High contrast and reduced motion hold.

### ART-51 · The display in play

- **Priority:** 1. **Way:** code. **Depends on:** ART-50
- **Owns:** `game/ui/hud/`, `game/weapons/weapon_hud.gd`, `game/weapons/weapon_aim_view.gd`, `game/stealth/stealth_marks.gd`, `game/traversal/` marks
- **Make:**
  - Health, stamina, load, clock, rounds, wounds, hotbar, prompts, notices, subtitles and aim, in one hand.
  - Marks on the ground for jumps, charges, pounces and falling machines, in one language of shapes.
  - Bars of the bosses with a crest each.
- **Done when:**
  - It is quieter than today when nothing happens.
  - No mark tells its meaning by color alone.

### ART-52 · Item icons

- **Priority:** 1. **Way:** painted. **Depends on:** ART-07
- **Owns:** `tools/artpaint/recipes/art_52.json`
- **Make:**
  - All icons that exist, one light from the upper left, one scale of detail, a clear outline on the dark slot.
  - A held weapon and its icon are the same thing.
- **Done when:**
  - Each is recognised at 40 pixels.

### ART-53 · An icon for each item

- **Priority:** 1. **Way:** painted. **Depends on:** ART-52
- **Owns:** `tools/artpaint/recipes/art_53.json`, `content/items/` (`icon` only)
- **Make:**
  - The 98 items that borrow a picture get their own, `icon.own.<item>`. The list says what each is and which it borrows; its text is in `content/text/`.
  - The ten blueprints share one kind of paper and differ in what is drawn on it.
- **Done when:**
  - No two items in the game share an icon.
  - Those of later regions stay out of the demo.

### ART-54 · Weapons in the hand

- **Priority:** 1. **Way:** painted. **Depends on:** ART-07
- **Owns:** `tools/artpaint/recipes/art_54.json`, `game/weapons/weapon_mods*` (what shows)
- **Make:**
  - 31 weapons and tools from above. Two states of wear and a bloody one, made by the script.
  - Fitted mods show: wire, tape, coil, wrap, ultraviolet strip, suppressor, laser.
  - Moving parts of guns as pieces of their own for ART-12.
- **Done when:**
  - The weapon in the hand can be told at normal zoom.

### ART-55 · Skills, mutations and sides

- **Priority:** 2. **Way:** painted. **Depends on:** ART-50
- **Owns:** `tools/artpaint/recipes/art_55.json`, `game/progression/`, `game/viral/ui/`, `game/factions/` (screens only)
- **Make:**
  - 60 skills, 9 mutations and 4 emblems as simple stamped signs, `icon.perks.*`, `icon.mutations.*`, `icon.factions.*`.
  - The skill page shows paths instead of three lists. Mutations get a picture of the hand that changes.
- **Done when:**
  - The three branches differ in shape, not only in color.

### ART-56 · Main menu, loading, death

- **Priority:** 1. **Way:** painted. **Depends on:** ART-07
- **Owns:** `tools/artpaint/recipes/art_56.json`, `game/ui/menus/ui_backdrop*`, `game/flow/loading_screen.gd`, the screens of `game/flow/`
- **Make:**
  - The menu: the Line at night in painted layers with moving searchlights, fog, rain and somebody on the wire. It changes with the furthest act reached.
  - A picture for loading each region, and one for death.
  - The title drawn as a sign, with the name as text that can be replaced, because the title of the game is not final.
- **Done when:**
  - It moves with little work for the machine and holds still with reduced motion.
  - No picture shows what the player has not yet reached.

### ART-57 · Faces for the first act

- **Priority:** 1. **Way:** painted. **Depends on:** ART-02, ART-50
- **Owns:** `tools/artpaint/recipes/art_57.json`, `content/npcs/` (new field `portrait`), `game/npc/npc_def.gd`, `game/dialogue/dialogue_screen.gd`
- **Make:**
  - Portraits from the chest up for the people of Millrace, the player in shadow, a radio for voices that are only heard, and a dark figure behind doors.
  - For those who speak often three moods as versions of one picture: calm, afraid, angry.
  - They breathe: slow layers, a blink, light that moves. The dialogue screen makes room on wide and small screens.
- **Done when:**
  - The face fits the voice in [story_bible.md](../features/story_bible.md) and the body in the world.
  - Wren is a radio until they are met in the Buffer.

### ART-58 · Map, journal, board and locks

- **Priority:** 2. **Way:** painted. **Depends on:** ART-50
- **Owns:** `game/worldmap/`, `game/quests/` (screens), `game/escape/board/`, `game/loot/locks/lockpick_view.gd`, `tools/artpaint/recipes/art_58.json`
- **Make:**
  - The paper road map with folds, stains and drawn symbols for places. Marks appear by pencil.
  - The journal as a line worker's log. The escape board with string, photographs and clippings.
  - The lock as a cut-open lock with pins that move. Evidence and letters as papers one can read.
- **Done when:**
  - Reading and finding take no longer than today.

### ART-59 · Gate: the first act

- **Priority:** 1. **Way:** all. **Depends on:** ART-10 to ART-24, ART-30 to ART-45, ART-50 to ART-54, ART-56, ART-57
- **Owns:** what its parts own
- **Make:**
  - Build the demo and the browser version. Take ART-01 again.
  - Play Millrace from the first morning to the bridge with the bot, damage off, and look at a film of it.
  - List what still looks old, borrowed or still, and mend it.
  - Measure against the limits in [animation.md](animation.md).
  - Bring [disclosure.md](../store/disclosure.md) up to date before anybody uploads this demo: it still says that no image model was used.
- **Done when:**
  - **Olli has played the demo and accepted it.** Then Olli decides whether to go on with the rest of the game.

## Wave 2: the rest of the game

Everything here can run side by side unless it says otherwise. Regions come in the order in which a run meets them.

### ART-60 · Lurker and Spitter

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-59
- **Owns:** `content/rigs/lurker.json`, `spitter.json`, `tools/artrender/lurker/`, `spitter/`
- **Make:**
  - The Lurker on the ceiling, seen only in the beam, falling, stunned and gone again.
  - The Spitter's throat that fills before it spits, and the glob in flight.
- **Done when:**
  - Hidden, the Lurker can be found by a careful eye.

### ART-61 · Bloater and Brute

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-59
- **Owns:** `content/rigs/bloater.json`, `brute.json`, `tools/artrender/bloater/`, `brute/`, `game/infected/types/brute/weak_wall.gd` (what shows)
- **Make:**
  - The Bloater that swells and bursts, with what is left of it.
  - The Brute's charge, the wall that stuns it, plates that break off, walls that come down.
- **Done when:**
  - The ground seems to feel the Brute before it is seen.

### ART-62 · Nightjar and the alpha of the Roost

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-59
- **Owns:** `content/rigs/nightjar.json`, `roost_alpha.json`, `tools/artrender/nightjar/`, `game/bosses/roost/` (what shows)
- **Make:**
  - The Nightjar on walls, edges and in the air, burnt by ultraviolet light.
  - The alpha: entry, pounces, cry, cable torn, yearlings, death. Its yearlings are Nightjars with a look of their own.
- **Done when:**
  - Its shadow arrives first.
  - The scripted fight wins as often as before.

### ART-63 · Caller and Cantor

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-59
- **Owns:** `content/rigs/caller.json`, `cantor.json`, `tools/artrender/caller/`, `cantor/`
- **Make:**
  - The Caller passes for a hurt person from afar and is wrong up close: the jaw is late, the knees bend the other way.
  - The Cantor's chest beats with its hum. The voices of the Deep Choir use its sheet with a look of their own.
- **Done when:**
  - On a second look the Caller can always be known.

### ART-64 · The Drift

- **Priority:** 2. **Way:** code. **Depends on:** ART-16, ART-59
- **Owns:** `game/infected/types/drift/`, `game/fx/crowd/` (new)
- **Make:**
  - 20 to 60 bodies that sway, stumble, bump and flow like one, with more kinds of walk and people from all regions.
  - Cheap bodies for the back rows, dust and steam above them, ground that shakes.
- **Done when:**
  - No two neighbours match.
  - 60 of them cost no more than today.

### ART-65 · The Foreman

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-59
- **Owns:** `content/rigs/foreman.json`, `tools/artrender/foreman/`, `game/bosses/foreman/` (what shows)
- **Make:**
  - Boiler plate over a man, a wrench as long as he is. The plate glows, cracks, and falls in the last third.
  - Valves turned by hand, the slam, winded, death among his machines.
- **Done when:**
  - One sees when he can be hurt.
  - The scripted fight wins as often as before.

### ART-66 · The Deep Choir

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-63
- **Owns:** `content/rigs/deep_choir.json`, `tools/artrender/deep_choir/`, `game/bosses/deep_choir/` (what shows)
- **Make:**
  - Eleven singers grown into one, each with its own timing. The crescendo runs through them.
  - Silenced by the horn, voices torn loose, a death in which one voice after the other stops.
- **Done when:**
  - It can be counted: eleven heads, fewer at the end.

### ART-67 · Machines of the Authority, and Gavel

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-59
- **Owns:** `tools/artrender/machines/`, `game/humans/machines/`, `game/bosses/gavel/` (what shows), `game/escape/river/river_patrol_look.gd`
- **Make:**
  - Drone that banks and lurches when hit, turret that unfolds, tracks and overheats, searchlight, patrol boat.
  - Gavel: marks, falls, lies open, repairs itself, is blown up by its own mines, dies.
- **Done when:**
  - Seeing, searching and shooting are three different looks.

### ART-68 · Named people and companions

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-22, ART-23, ART-59
- **Owns:** `tools/artrender/people/`, `content/npcs/`, `content/companions/` (looks only)
- **Make:**
  - A body of their own for the six companions, and for Osei, Sayre, Tran, Brandt, Kowal, Lindqvist, Aurel, Solvay, Hale, Reyes, Wren, Sorrel and Lou Fenwick.
  - The people of each region from sets of that region: six more sets.
  - Each companion has an idle habit and shows what they are good at in the hideout.
- **Done when:**
  - A companion is found in a fight at once, and never mistaken for the player.

### ART-69 · Faces for everybody else

- **Priority:** 2. **Way:** painted. **Depends on:** ART-57, ART-59
- **Owns:** `tools/artpaint/recipes/art_69.json`, `content/npcs/` (`portrait`)
- **Make:**
  - The people of the other regions and of the encounters, as in ART-57. Three moods for companions and leaders, one for the others.
  - Those of later acts stay out of the demo.
- **Done when:**
  - Laid side by side, no two could be taken for each other.

### ART-70 · Brennock: ground, buildings and things

- **Priority:** 2. **Way:** painted. **Depends on:** ART-30, ART-31, ART-59
- **Owns:** `tools/artpaint/recipes/art_70.json`, `content/locations/brennock/` and `content/regions/_plans/` (art only)
- **Make:**
  - Soot, wet slabs, neon that is out, roofs as a second city with washing lines, tanks and gardens.
  - Bus, helicopter wreck, mast, market, marquee, billboard, floodlights, weak roofs that sag.
  - What was drawn and never placed: billboard, water tank, market stall, marquee, gurney.
- **Done when:**
  - Roof, street and den are three moods of one town.

### ART-71 · The Stacks: ground, buildings and things

- **Priority:** 2. **Way:** painted. **Depends on:** ART-30, ART-31, ART-59
- **Owns:** `tools/artpaint/recipes/art_71.json`, `content/locations/stacks/` and `content/regions/_plans/` (art only)
- **Make:**
  - Oil, salt and rust. Containers in five colors with dents and invented marks, tanks, wagons, silos, laboratory.
  - Water with a film of oil.
- **Done when:**
  - One finds the way by the big shapes.

### ART-72 · Coldwater Valley: ground, buildings and things

- **Priority:** 2. **Way:** painted. **Depends on:** ART-30, ART-31, ART-59
- **Owns:** `tools/artpaint/recipes/art_72.json`, `content/locations/coldwater/` and `content/regions/_plans/` (art only)
- **Make:**
  - Corn, fern, stubble and forest that move with ART-40. Barns, mill, mine, campsite, airfield, the signs of the Choir.
- **Done when:**
  - It is the most beautiful region by day and the worst by night.

### ART-73 · The Buffer: ground, buildings and things

- **Priority:** 2. **Way:** painted. **Depends on:** ART-30, ART-31, ART-59
- **Owns:** `tools/artpaint/recipes/art_73.json`, `content/locations/buffer/` and `content/regions/_plans/` (art only)
- **Make:**
  - Ash, scorched ground, craters, wire, posts, tents, blast walls, stumps, trucks.
- **Done when:**
  - Order made by people against burnt land: both can be seen in each picture.

### ART-74 · The way out: Under

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-72
- **Owns:** `tools/artrender/under/`, `game/escape/under/` (what shows)
- **Make:**
  - Timbers that groan and split, falls of rock, dust, water that rises, lamps that go out one after the other, daylight at the end.
- **Done when:**
  - One sees where it will come down next.

### ART-75 · The way out: River

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-43, ART-71
- **Owns:** `tools/artrender/boats/`, `game/vehicles/boat/`, `game/escape/river/` (what shows)
- **Make:**
  - The boat with wake, tilt, damage and people in it. Waves in a storm, buoys, the boom, floating things.
  - Searchlights on water.
- **Done when:**
  - Speed and drift are felt without the display.

### ART-76 · The ways out: Paper and Signal

- **Priority:** 2. **Way:** painted. **Depends on:** ART-21, ART-58
- **Owns:** `tools/artpaint/recipes/art_76.json`, `game/escape/paper/`, `game/escape/signal/` (what shows)
- **Make:**
  - Checkpoint 9: the queue, the desk, stamps, papers held to the light, faces that decide.
  - The mast: transmitter with needles and glow, cables, the siege on the roof, the message going out.
- **Done when:**
  - Doubt can be read in the face of the sergeant.

### ART-77 · The way out: Air

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-72
- **Owns:** `tools/artrender/air/`, `game/escape/air/` (what shows)
- **Make:**
  - The helicopter being mended, starting, blowing grass and dust, taking off. The night at Tanner Field.
  - The flight: land that passes below in layers, drones, fire from the Line.
- **Done when:**
  - Taking off is the best moment of the route.

### ART-78 · Dangerous machines and places

- **Priority:** 2. **Way:** rendered. **Depends on:** ART-59
- **Owns:** `tools/artrender/hazards/`, `game/hazards/` (what shows)
- **Make:**
  - Crane, load and shadow, shutters, valves, leaks, live floors, conveyor, switches. Roofs that crack before they give, car alarms, mines, fuse boxes.
- **Done when:**
  - Each warns in the same language as the marks of ART-51.

### ART-79 · What the player wears

- **Priority:** 3. **Way:** rendered. **Depends on:** ART-10, ART-53, ART-59
- **Owns:** `tools/artrender/player_gear/`, `game/player/`, `game/items/` (one call)
- **Make:**
  - Helmets, hoods, masks, goggles, coats, vests, cloaks, lamps and three sizes of pack can be seen on the body, in groups of a shape with colors of their own.
  - The contractor's uniform and the disguises.
- **Done when:**
  - The player stays the warmest figure on the screen, whatever they wear.

### ART-80 · Story pictures that move

- **Priority:** 2. **Way:** painted. **Depends on:** ART-02, ART-59
- **Owns:** `tools/artpaint/recipes/art_80.json`, `game/escape/endings/ending_slide.gd`, `ending_backdrop*`
- **Make:**
  - 27 pictures painted anew in three to five layers at 3840 x 2160, shown with slow depth, fog, rain, light and one thing that lives in each.
  - Quiet in the lower third, where the text stands. People have no faces, so that the player can be anyone.
- **Done when:**
  - All together add no more than 25 MB, measured after storing them lossy.
  - `image` of every slide still finds its picture.

### ART-81 · Scenes at the turning points

- **Priority:** 2. **Way:** code. **Depends on:** ART-20, ART-62, ART-65 to ART-67, ART-80
- **Owns:** `game/scenes/` (new), small calls in `game/opening/`, `game/bosses/`, `game/act1/`, `game/dens/`
- **Make:**
  - Short scenes in the game's own view, under 15 seconds, always skippable: the opening, each boss waking and dying, the bridge at the end of the first act, a den cleared, each of the five departures.
  - A small tool for camera, bodies, light and sound on a line of time.
- **Done when:**
  - Skipping leaves the same state as watching.
  - The bots run through without waiting.

### ART-82 · Gate: the whole game

- **Priority:** 2. **Way:** all. **Depends on:** ART-60 to ART-81
- **Owns:** what its parts own
- **Make:**
  - Take ART-01 of all regions and compare them side by side.
  - Run the bots of [fullrun.md](../features/fullrun.md) on every route, and look at films of the five escapes.
  - Mend what is left on `python3 tools/art/status.py`.
- **Done when:**
  - Nothing old is left in the status list.
  - **Olli has seen the films and accepted them.**

## Wave 3: finish

### ART-85 · Pictures for achievements

- **Priority:** 2. **Way:** painted. **Depends on:** ART-55
- **Owns:** `tools/artpaint/recipes/art_85.json`, `content/achievements/` (`picture` only), `tools/release/`
- **Make:**
  - 40 badges with a grey version each, `icon.badges.*`, in the size that Steam asks for. Check it on Steam's pages first.
- **Done when:**
  - None borrows an item any more, and the export in `badges/` is renewed.

### ART-86 · Plates for the field guide

- **Priority:** 3. **Way:** painted. **Depends on:** ART-82
- **Owns:** `tools/artpaint/recipes/art_86.json`, `game/guide/`
- **Make:**
  - A drawn plate for each enemy, like the notes of a doctor who was in a hurry. The moving body stays beside it.
- **Done when:**
  - A plate appears only when the guide would show the enemy.

### ART-87 · Icon, title and store pictures

- **Priority:** 2. **Way:** painted. **Depends on:** ART-82
- **Owns:** `tools/icon/`, `docs/store/`, `tools/release/demo/store_art.sh`, `tools/artpaint/recipes/art_87.json`
- **Make:**
  - Key art in layers, 3840 pixels wide: the player with the torch, the Line behind, the state between.
  - All sizes in [the store guide](../store/README.md), made from it, and the icon of the game.
  - Go through [disclosure.md](../store/disclosure.md) again: it has to name every tool that made art.
- **Done when:**
  - The small capsule reads at 120 pixels.
  - Nothing is uploaded or published. Olli does that.

### ART-88 · Trailer and screenshots

- **Priority:** 2. **Way:** code. **Depends on:** ART-87
- **Owns:** `tools/release/demo/capture/`, `docs/store/`
- **Make:**
  - Film the trailer and the nine screenshots again. Places have moved since, so check each shot.
- **Done when:**
  - Every picture shows only what the game does.

### ART-89 · One hand

- **Priority:** 1. **Way:** all. **Depends on:** ART-82
- **Owns:** whatever it finds, one pull request for each kind
- **Make:**
  - Lay everything of one kind side by side: outline, scale, contrast, saturation, wear. Repaint what falls out.
  - Watch every clip once more at full speed in the game, not as a strip.
- **Done when:**
  - A list of at least 30 findings, each mended or answered.

### ART-90 · Speed and size

- **Priority:** 1. **Way:** code. **Depends on:** ART-82
- **Owns:** `game/core/assets/` in a pull request of its own, `tools/benchmark/`, import settings
- **Make:**
  - Measure every region, the browser version and loading against [performance.md](../performance.md) and the limits in [animation.md](animation.md).
  - Pack, share, halve or drop what is over.
- **Done when:**
  - All limits hold. What needs a real Steam Deck or graphics card is listed for Olli.

### ART-91 · Can everybody read it

- **Priority:** 1. **Way:** all. **Depends on:** ART-82
- **Owns:** `game/accessibility/`, `docs/features/accessibility.md`
- **Make:**
  - Judge it in three kinds of color blindness, in high contrast, with reduced motion and flashes, at 1280 x 800, on a phone and in the dark.
- **Done when:**
  - Danger, enemies, loot and the way on are found in each.

### ART-92 · Close the old way

- **Priority:** 2. **Way:** code. **Depends on:** ART-89, ART-90
- **Owns:** `tools/artgen/`, `docs/style/`, `docs/features/art.md`, `docs/plan.md`
- **Make:**
  - Delete what `tools/artgen/` no longer draws, the parts of the puppets, and the code that moved them. Move its palette to where it is still used.
  - Rewrite the style guide for the two new ways.
- **Done when:**
  - `make art` is gone, or draws only what is still in use.
  - A new agent can add a prop and a body from the documents alone.

### ART-93 · Gate: ready to sell

- **Priority:** 1. **Way:** all. **Depends on:** ART-85, ART-87 to ART-92
- **Owns:** nothing
- **Make:**
  - Build all versions, take ART-01 a last time, and put before and after on one page.
- **Done when:**
  - **Olli has accepted it.**
