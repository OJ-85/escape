# Escape: backlog

This is the build backlog for Escape. Read `docs/plan.md` first for the game design, the architecture and the rules for parallel work. All items here are built. The work on new art and animation has a backlog of its own: [art/backlog.md](art/backlog.md).

- There are 57 items: 1 foundation item, then five waves (A to E).
- Each wave ends at a gate. Start a wave only after the gate before it has merged.
- Inside a wave, items can run at the same time unless the "Depends on" line names an item from the same wave.
- Items marked **unblocker** should start first in their wave, because the most other items wait on them.

## How to brief a thread

Give each thread one item. The brief should contain:

1. The item ID and title, and a link to this file and to `docs/plan.md`.
2. The instruction to read `CLAUDE.md` and `docs/contracts/` before writing code.
3. The reminder that the thread may only edit the paths its item owns, plus the standard paths below.
4. Olli's standing permission to merge once checks pass.

## Standard paths every item owns

Besides the paths listed on the item, every item owns these for its own feature name:

- `tests/unit/<feature>/` and `tests/scenario/<feature>/`
- `docs/features/<feature>.md`
- `content/text/<feature>.csv`
- `content/extensions/*/<feature>.json`
- `game/<feature>/sandbox/`
- `tests/golden/<feature>/`
- `content/tuning/<feature>.json`, `content/noise/<feature>.json` and `content/settings/<feature>.json`
- `assets/manifest/<feature>.json`, `assets/ledger/<feature>.csv` and `tools/validate/check_<feature>.py`

## Frozen shared paths

After F1 merges, these change only through a separate contract pull request (see `docs/plan.md`, "Rules for parallel threads"):

`project.godot`, `export_presets.cfg`, `game/core/`, `addons/`, `.github/`, `tools/ci/`, `docs/contracts/`

## Definition of done for every item

- Unit tests cover the logic. Gameplay features add at least one scenario test.
- Lint, import, tests and golden screenshots pass in continuous integration.
- A sandbox map shows the feature working on its own.
- `docs/features/<feature>.md` explains how it works, its tunable values and its debug commands.
- All player-facing text uses translation keys. Every new asset has a manifest entry.
- Tunable numbers live in data files, not in code.

## Overview

| Wave | Purpose | Items | Gate at the end |
| --- | --- | --- | --- |
| Foundation | Repository, toolchain, shared contracts | F1 | Foundation merged, checks green |
| A | Core systems, each in its own folder | A1 to A11 | A12: first playable room |
| B | Game systems built on the core | B1 to B15 | All B items merged |
| C | Vertical slice: the Millrace region, start to first boss | C1 to C3 | C4: vertical slice build for Olli |
| D | Full production: four more regions, story, routes, content | D1 to D16 | D items merged: content complete |
| E | Ship: balance, performance, platform, polish, QA | E1 to E9 | Release candidate |

## Dependency table

| ID | Item | Depends on | Can run alongside |
| --- | --- | --- | --- |
| F1 | Foundation | none | nothing, it runs alone |
| A1 | Player controller and camera | F1 | all of A1 to A11 |
| A2 | World framework and map compiler | F1 | all of A1 to A11 |
| A3 | Sight, light and day-night | F1 | all of A1 to A11 |
| A4 | Combat core | F1 | all of A1 to A11 |
| A5 | Infected behaviour core | F1 | all of A1 to A11 |
| A6 | Items and inventory | F1 | all of A1 to A11 |
| A7 | Interface framework | F1 | all of A1 to A11 |
| A8 | Audio and noise | F1 | all of A1 to A11 |
| A9 | Saves, settings and game flow | F1 | all of A1 to A11 |
| A10 | Art generator and style kit | F1 | all of A1 to A11 |
| A11 | Test bot and scenario harness | F1 | all of A1 to A11 |
| A12 | Gate: first playable room | A1 to A11 | nothing, it runs alone |
| B1 | Traversal and parkour | A12 | all of B except as noted |
| B2 | Weapons, ranged and throwables | A12 | all of B |
| B3 | Stealth and detection | A12 | all of B |
| B4 | Infected roster I | A12 | all of B |
| B5 | Night director and hordes | A12 | all of B |
| B6 | Hideout | A12 | all of B |
| B7 | Crafting and workbench | A12 | all of B |
| B8 | Loot, scavenging and trade | A12 | all of B |
| B9 | Viral Load and wounds | A12 | all of B |
| B10 | Dialogue, quests and factions | A12 | all of B |
| B11 | Progression and death | A12 | all of B |
| B12 | Region generator and world map | A12 | all of B |
| B13 | Human enemies | A12, B2 | starts after B2 merges |
| B14 | Escape board and route framework | A12, B10 | starts after B10 merges |
| B15 | Art and audio kit II | A12 | all of B |
| C1 | Millrace locations | B6, B8, B12 | C2, C3 |
| C2 | Act 1 story, tutorial and radio | B10, B14 | C1, C3 |
| C3 | Dens and the first boss | B4, B5, B9 | C1, C2 |
| C4 | Gate: vertical slice | C1, C2, C3, all of B | nothing, it runs alone |
| D1 | Brennock region | C4 | D2, D3, D4, D5, D11 to D15 |
| D2 | The Stacks region | C4 | D1, D3, D4, D5, D11 to D15 |
| D3 | Coldwater Valley region | C4 | D1, D2, D4, D5, D11 to D15 |
| D4 | The Buffer region | C4 | D1, D2, D3, D5, D11 to D15 |
| D5 | Main story, acts 2 and 3 | C4 | D1 to D4, D11 to D15 |
| D6 | Route: Paper | D4, D5 | other routes |
| D7 | Route: Under | D3, D4, D5 | other routes |
| D8 | Route: Signal | D1, D5 | other routes |
| D9 | Route: River | D2, D4, D5 | other routes |
| D10 | Route: Air | D3, D5 | other routes |
| D11 | Jobs, side stories and encounters | C4 | all of D |
| D12 | Full item, weapon, perk and mutation set | C4 | all of D |
| D13 | Companions and survivors | C4 | all of D |
| D14 | Art pass: regions, bosses and weather | C4 | all of D |
| D15 | Audio pass: music suites and full sound set | C4 | all of D |
| D16 | Endings and epilogues | D6, D7, D8 | D9, D10 |
| E1 | Balance and difficulty modes | all of D | all of E |
| E2 | Performance and Steam Deck | all of D | all of E |
| E3 | Accessibility | all of D | all of E |
| E4 | Localisation | all of D | all of E |
| E5 | Steam integration | C4 | all of E, can start early |
| E6 | Onboarding and interface polish | all of D | all of E |
| E7 | Full-run QA and soak | all of D | all of E |
| E8 | Demo build and store kit | C4 | all of E, can start early |
| E9 | Replay features | all of D | all of E |

## Foundation

### F1 · Foundation

- **Depends on:** nothing. Nothing else starts until this merges.
- **Owns:** the whole repository skeleton, including every frozen shared path.
- **Build, pull request 1, toolchain:**
  - `tools/get_godot.sh` pins Godot 4.8 stable with a checksum and fetches export templates on demand.
  - `make setup`, `make lint`, `make test`, `make golden`, `make run-headless`, `make export-linux`, `make export-windows`.
  - `tools/ci/run_all.sh` discovers and runs lint, import, unit, scenario and golden tests. The workflow in `.github/workflows/ci.yml` only calls this script, so later items never edit the workflow.
  - GUT vendored in `addons/gut`, gdtoolkit configuration, `.gitignore`, `.gitattributes`, `README.md`, `CLAUDE.md` with the thread rules, and the licence ledger scaffold.
- **Build, pull request 2, skeleton and contracts:**
  - `project.godot`: Compatibility renderer, 1920 by 1080 with canvas scaling, the full input action list, named physics layers, the audio bus layout and the autoload list.
  - `game/core/`: per-domain event buses, the components (`HealthComponent`, `Hitbox`, `Hurtbox`, `NoiseEmitter`, `LightSensor`, `LevelBody`, `Interactable`, `Saveable`), content registries with JSON schema validation, the extensions registry, `GameClock`, `Rng`, the game state machine, the `SaveService` interface with an in-memory stub, the `Platform` interface with a null implementation, the debug console and overlay host, and a base interface theme.
  - Extension slots: `player`, `hud`, `world_systems`, `workbench_panels`, `pause_tabs`, `debug_overlays`.
  - A boot scene that opens a sandbox room with a placeholder actor, plus one passing unit test, scenario test and golden screenshot.
  - `docs/contracts/`: layers, input actions, buses, groups, event catalogue, component interfaces, content schema guide, extension slots, save contract, map blueprint format, asset manifest format, naming.
  - `game/example_feature/`: a tiny feature that shows the whole pattern end to end.
- **Done when:** in a fresh container `make setup && make test` passes in under 10 minutes; checks are green on the main branch; the Linux export starts under a virtual display; the Windows export builds; every contract has a page.

## Wave A: core systems

All of A1 to A11 depend only on F1 and can run at the same time. Suggested first six: A1, A2, A3, A4, A5, A6.

### A1 · Player controller and camera

- **Depends on:** F1
- **Owns:** `game/player/`
- **Build:** analogue movement with walk, jog and sprint; stamina; dodge; mouse aim and twin-stick aim; the player scene with the `player` extension slot; camera follow with look-ahead, zoom and shake interface; gamepad support.
- **Done when:** a scenario bot can steer the player around a sandbox course within timing targets; speeds and stamina match the data file; keyboard and gamepad both pass input tests.

### A2 · World framework and map compiler (unblocker)

- **Depends on:** F1
- **Owns:** `game/world/`, `tools/mapc/`, `content/locations/_sandbox/`
- **Build:** the three height levels with `LevelBody` collision filtering; the `mapc` compiler from text blueprints to scenes with tiles, walls, light occluders and navigation per level; a validator for reachability, exits and marker counts; doors, windows and container shells as `Interactable`; chunk loading and unloading; three sandbox maps.
- **Done when:** `mapc` compiles and validates the sandbox maps in continuous integration; a bot can path between any two reachable points on one level; chunks stream with no frame over 20 ms on the reference scene.

### A3 · Sight, light and day-night (unblocker)

- **Depends on:** F1
- **Owns:** `game/senses/`, `game/fx/lighting/`
- **Build:** the sight cone with wall occlusion; memory rendering outside the cone with creatures hidden; the day, dusk, night and dawn ambient driven by `GameClock`; the torch and world lights; `LightSensor` exposure values; a visibility score for the player; hooks for rain and fog.
- **Done when:** golden screenshots match for noon, dusk, night with torch and night without; exposure and visibility values pass unit tests on fixed scenes; 12 shadow lights hold the frame budget under software rendering scaled targets.

### A4 · Combat core

- **Depends on:** F1
- **Owns:** `game/combat/`
- **Build:** damage types and resolution; hit and hurt volumes filtered by height level; the melee attack state machine with light, heavy and charged attacks, shove and block; hit-stop, knockback and stagger; limb damage; health and death; the wound states for bleeding and fracture; a training dummy.
- **Done when:** damage tables pass unit tests; a scenario shows three light hits killing a reference target; attacks never land across height levels.

### A5 · Infected behaviour core (unblocker)

- **Depends on:** F1
- **Owns:** `game/infected/` (core and the Husk and Sprinter types), `content/enemies/`
- **Build:** perception through sight, exposure and noise events; a state machine for dormant, idle, investigate, chase, attack and stagger; navigation with avoidance on one level; daylight slowdown; three levels of simulation detail; `EnemyDef` data; the Husk and the Sprinter.
- **Done when:** scenarios show infected investigating a noise, chasing on sight and losing the player; 150 active infected hold the frame budget in a headless performance test; adding a type needs only a definition file and an optional behaviour script.

### A6 · Items and inventory (unblocker)

- **Depends on:** F1
- **Owns:** `game/items/`, `content/items/`
- **Build:** the `ItemDef` schema; the slot grid model with stacking; the hotbar; equipment slots; pick up, drop, split and use; container storage; a working inventory screen on the base theme; the first 30 items as data.
- **Done when:** inventory operations pass unit tests including full-grid cases; items survive a save and load through the stub; a bot can loot a container and equip a weapon.

### A7 · Interface framework

- **Depends on:** F1
- **Owns:** `game/ui/`
- **Build:** the theme and shared widgets; the display shell with the `hud` extension slot and the health, stamina and Viral Load tag; main menu, pause menu with `pause_tabs`, settings screens; input remapping; gamepad glyphs; subtitles; notification toasts; interface scaling.
- **Done when:** every menu is fully usable by gamepad alone; remapped inputs persist; golden screenshots match at 720p, 1080p and 4K.

### A8 · Audio and noise

- **Depends on:** F1
- **Owns:** `game/audio/`, `tools/sfxgen/`, `assets/generated/audio/`
- **Build:** pooled sound playback by asset ID; the noise event system behind `NoiseEmitter`; on-screen ripples for unseen sounds; occlusion by walls and height levels; reverb zones; the four-layer music player; the first 60 generated sounds.
- **Done when:** noise radii match the data file in unit tests; ripples point at their source within 5 degrees in a scenario; music layers cross-fade without clicks in an offline render test.

### A9 · Saves, settings and game flow

- **Depends on:** F1
- **Owns:** `game/saves/`, `game/flow/`
- **Build:** the real `SaveService` with three slots, autosave and keepsake saves; versioning with migrations; atomic writes and corruption recovery; settings persistence; new game with a seed; loading screens; the full boot to ending flow.
- **Done when:** a save round-trips every registered `Saveable` in a property test; a deliberately corrupted file falls back to the previous save; a version 1 fixture loads after a schema bump.

### A10 · Art generator and style kit

- **Depends on:** F1
- **Owns:** `tools/artgen/`, `assets/generated/sprites/`, `assets/manifest/`, `game/fx/post/`, `docs/style/`
- **Build:** the palette and style guide; generators for tiles, props, decals and normal maps; the cut-out rig format with a player rig and Husk and Sprinter rigs; blood, dust and spark effects; the screen effect stack with grain, vignette and colour grades; the manifest and licence checks.
- **Done when:** `make art` regenerates every asset byte for byte; the manifest check runs in continuous integration; a golden screenshot of the style test scene is approved by Olli.

### A11 · Test bot and scenario harness

- **Depends on:** F1
- **Owns:** `tools/bot/`, `tests/scenario/_harness/`, `tests/golden/_harness/`, `tools/sim/`
- **Build:** a bot that drives input actions; a scenario format with steps and assertions; the golden screenshot runner with tolerance and a diff report; the balance simulation runner that writes CSV; a performance probe; documentation with examples.
- **Done when:** the three example scenarios run headless in under 60 seconds; a deliberately broken shader fails the golden test with a readable diff; a 100-day simulation writes metrics.

### A12 · Gate: first playable room

- **Depends on:** A1 to A11
- **Owns:** `game/world/first_playable/`, and may change frozen paths to close contract gaps.
- **Build:** one compiled map where the player moves, sees by cone and torch, fights Husks and Sprinters that hear and see, loots a container, saves and loads, with sound, ripples, display and screen effects. Fix every contract gap found and update `docs/contracts/`.
- **Done when:** a scenario plays the whole room start to finish; the Linux and Windows builds are attached to the pull request; Olli has a build to try with a short list of feel questions.

## Wave B: game systems

All B items depend on A12. B13 also waits for B2, and B14 also waits for B10. Suggested first six: B1, B2, B5, B6, B10, B12.

### B1 · Traversal and parkour (unblocker)

- **Depends on:** A12
- **Owns:** `game/traversal/`
- **Build:** vault, slide, climb, mantle, rooftop gap jumps, ziplines, drops with roll, the grapple line; transitions between height levels; traversal markers emitted by `mapc`; the Flow meter; rooftop rendering with the street dimmed below; infected that vault and climb by type flag.
- **Done when:** a bot completes a rooftop course under a par time; every move has a failure case that is tested, such as a gap that is too wide; Flow values match the data file.

### B2 · Weapons, ranged and throwables (unblocker)

- **Depends on:** A12
- **Owns:** `game/weapons/`, `content/weapons/`
- **Build:** `WeaponDef`; durability and repair; two mod slots with four starter mods; pistol, shotgun, rifle, crossbow and flare gun with ammunition and noise; five throwables with arcs across height levels; a repair and mod panel registered in `workbench_panels`.
- **Done when:** durability and mod effects pass unit tests; each gun's noise radius reaches infected in a scenario; thrown objects land within tolerance of the aim point.

### B3 · Stealth and detection

- **Depends on:** A12
- **Owns:** `game/stealth/`
- **Build:** awareness levels built from visibility and noise; search and lose behaviour; takedowns from behind and drop attacks; distraction logic for bottles and firecrackers; awareness indicators; crouch movement.
- **Done when:** a bot crosses a guarded sandbox unseen using a distraction; detection times at set distances and light levels match the data table.

### B4 · Infected roster I

- **Depends on:** A12
- **Owns:** `game/infected/types/` for crawler, shrieker, bloater, lurker, spitter and brute
- **Build:** the six types with their definitions, behaviours, rigs from the art kit and sound signatures; barricade and wall breaking for the Brute; acid damage to durability and barricade health; gas clouds as a shared hazard.
- **Done when:** each type has a scenario showing its signature behaviour and its counter; a mixed group of 60 holds the frame budget.

### B5 · Night director and hordes (unblocker)

- **Depends on:** A12
- **Owns:** `game/director/`, `game/infected/types/nightjar/`, `game/infected/types/drift/`, `content/night_events/`
- **Build:** the night spawn budget from day, region, Heat and Viral Load; wave composition and entry point choice; the night event framework with five starter events; the Drift horde as a flow-field group; the Nightjar with climbing, pack tactics and UV avoidance; a debug overlay of the budget.
- **Done when:** a 100-night simulation shows budget and spawn counts inside the target bands; a Drift of 60 moves through a street map inside the frame budget; a Nightjar pack hunts a bot across rooftops and breaks off at a UV lamp.

### B6 · Hideout (unblocker)

- **Depends on:** A12
- **Owns:** `game/hideout/`, `content/hideout/`
- **Build:** claiming; barricades with health and repair; four traps; the generator, fuel and a power grid with loads; UV lamps that repel and burn; bed and safe sleep with time skip and save; storage; Heat tracking; hideout markers in map blueprints.
- **Done when:** a scenario survives night 1 behind barricades and fails it with the doors open; power load and fuel use match the data file; sleep is refused while enemies are near.

### B7 · Crafting and workbench

- **Depends on:** A12
- **Owns:** `game/crafting/`, `content/recipes/`
- **Build:** recipes and blueprints as data; field crafting; the four-tier workbench with the `workbench_panels` slot; crafting queue and interface; the stove for cooking; 25 starter recipes.
- **Done when:** recipe validation runs in continuous integration and rejects unknown items; a bot crafts a bandage in the field and a weapon at a bench; tier gating is tested.

### B8 · Loot, scavenging and trade

- **Depends on:** A12
- **Owns:** `game/loot/`, `game/trade/`, `content/loot/`, `content/traders/`
- **Build:** loot tables with tiers, regional scarcity and a night-only tier; seeded container fill; search time and search noise; lockpicking; barter trade with reputation price shifts; trader stock and restock.
- **Done when:** a simulation of 1,000 containers matches the table odds within 2%; the same seed gives the same loot; a barter trade round-trips through save and load.

### B9 · Viral Load and wounds

- **Depends on:** A12
- **Owns:** `game/viral/`, `content/mutations/`
- **Build:** the Viral Load meter with its sources and sinks; the four thresholds and their effects; three starter mutations; hallucinations as false ripples and phantom figures; suppressants; bite handling; the respirator and den air; display and screen effects per threshold.
- **Done when:** threshold transitions pass unit tests in both directions; phantoms never deal damage or block movement; a golden screenshot exists for each threshold's screen effect.

### B10 · Dialogue, quests and factions (unblocker)

- **Depends on:** A12
- **Owns:** `game/dialogue/`, `game/quests/`, `game/factions/`, `game/npc/`, `content/dialogue/_schema/`, `content/quests/_schema/`
- **Build:** a dialogue format with conditions and effects and its interface; the quest state machine with objectives and a journal; faction reputation with its effects; a base character with schedule and interaction; the radio; validators for dialogue and quest files; one sample quest for each objective type.
- **Done when:** validators catch dead ends and unknown IDs; quest and reputation state round-trips through saves; a bot completes the sample quests.

### B11 · Progression and death

- **Depends on:** A12
- **Owns:** `game/progression/`, `content/perks/`
- **Build:** experience from event bus signals; the Agility, Force and Wits trees with 10 levels each; the perk framework with 12 starter perks; the night experience bonus; death, dawn respawn and backpack recovery; the difficulty mode framework including One Life and Open Clock.
- **Done when:** experience curves match the data file; a death scenario respawns at the right hideout with the backpack recoverable; One Life deletes the save on death in a test.

### B12 · Region generator and world map (unblocker)

- **Depends on:** A12
- **Owns:** `game/worldgen/`, `game/worldmap/`, `content/regions/_schema/`
- **Build:** seeded assembly of a region from location blueprints on a road and block grid; landmark placement rules; crossings between regions; region-scale streaming; abstract population simulation for unloaded areas; the paper map with exploration fog and hand notes; a region validator.
- **Done when:** 200 seeds of a test region all validate with every location reachable; the same seed always builds the same region; a region loads in under 10 seconds.

### B13 · Human enemies

- **Depends on:** A12, B2
- **Owns:** `game/humans/`, `content/enemies/humans/`
- **Build:** scavengers with clubs and guns; FCA troopers with cover use, torches and squad calls; the patrol drone with a spotlight; fixed turrets; searchlights that feed player visibility; the Choir acolyte; surrender and flee states.
- **Done when:** a scenario shows a squad flanking a bot in cover; searchlight exposure matches visibility tests; humans and infected fight each other when they meet.

### B14 · Escape board and route framework

- **Depends on:** A12, B10
- **Owns:** `game/escape/`, `content/routes/_schema/`
- **Build:** route definitions with requirements; the escape board in the hideout; the Cauterize clock with delay actions and warnings; the ending resolver with the three modifiers; the epilogue slide player; the Ash ending; a sample route that can be finished in the sandbox.
- **Done when:** the sample route can be completed by a bot from board to ending; the clock ends a run on the right day and respects delays; the resolver passes a table test of every modifier combination.

### B15 · Art and audio kit II

- **Depends on:** A12
- **Owns:** new files under `assets/generated/`, new generators under `tools/artgen/` and `tools/sfxgen/`
- **Build:** rigs and sprites for the six roster I types, the Nightjar and the human enemies; weapon and item icons from a generator; hideout fittings; Millrace tiles and props; 240 more sounds; the Millrace music suite in four layers.
- **Done when:** every definition added in wave B resolves to a real asset, with no placeholders left in the manifest report for Millrace.

## Wave C: vertical slice

The slice is the Millrace region from the first minute to the first boss, at the quality the whole game should reach. C1, C2 and C3 can run at the same time.

### C1 · Millrace locations

- **Depends on:** B6, B8, B12
- **Owns:** `content/locations/millrace/`, `content/regions/millrace.json`, `content/loot/millrace/`
- **Build:** 25 location blueprints with 8 landmarks, including the school, the strip mall, the water tower and the commuter station; two hideouts; one trader; three den shells; set dressing rules; loot placement.
- **Done when:** the region validates across 200 seeds; a bot walks from the start to the Brennock crossing; each location has a screenshot in the pull request.

### C2 · Act 1 story, tutorial and radio

- **Depends on:** B10, B14
- **Owns:** `content/quests/act1/`, `content/dialogue/act1/`, `game/tutorial/`
- **Build:** the opening; the six-day Act 1 quest line; Wren's radio conversations; tutorial prompts that teach through play; four Millrace characters; four Holdout jobs; the first escape board reveal.
- **Done when:** a bot completes Act 1 start to finish; no dialogue file fails validation; a new player build has no blocking text prompts longer than two lines.

### C3 · Dens and the first boss

- **Depends on:** B4, B5, B9
- **Owns:** `game/dens/`, `game/bosses/den_mother/`, `content/dens/millrace/`
- **Build:** den rules with dormant infected, den air, breaker switches and bloom harvest; three Millrace den interiors; the Den Mother fight in the school gym; hideout unlock on clearing a den.
- **Done when:** a scenario clears a den by stealth and another wakes it by noise; a bot with scripted tactics beats the Den Mother and a bot without them loses.

### C4 · Gate: vertical slice

- **Depends on:** C1, C2, C3 and every B item
- **Owns:** integration across features, and may change frozen paths.
- **Build:** integrate the slice; game feel pass on hits, camera, sound and controller rumble; first balance simulation and tuning for days 1 to 6; performance pass to hold 60 frames per second; interface consistency pass; bug fixing; a playtest build with a question sheet.
- **Done when:** a full-run bot plays days 1 to 6 on three seeds without a blocker; builds for Windows and Linux are delivered to Olli; the playtest questions are answered and logged as follow-up items.

## Wave D: full production

D1 to D5 and D11 to D15 can start together after C4. The route items D6 to D10 start as their regions merge. D16 comes last.

### D1 · Brennock region (unblocker)

- **Depends on:** C4
- **Owns:** `content/locations/brennock/`, `content/regions/brennock.json`, `content/dens/brennock/`, `game/bosses/roost/`, `content/quests/brennock/`
- **Build:** 25 locations with a connected rooftop network and ziplines; the bus terminal settlement; the TV mast; three dens; the Roost boss fight; region hazards; 10 Holdout jobs placed.
- **Done when:** the region validates across 200 seeds; a bot crosses the region by rooftop only; the boss has winning and losing scenario runs.

### D2 · The Stacks region (unblocker)

- **Depends on:** C4
- **Owns:** `content/locations/stacks/`, `content/regions/stacks.json`, `content/dens/stacks/`, `game/bosses/foreman/`, `game/hazards/industrial/`, `content/quests/stacks/`
- **Build:** 25 locations across port, rail yards, refinery and the Ostrander campus; gas leaks, power routing and cranes as hazards; the Ferrymen dock and black market; three dens; the Foreman boss fight; 10 Ferrymen jobs placed.
- **Done when:** validation, a bot crossing and boss scenarios all pass as for D1; each hazard has a unit-tested rule set.

### D3 · Coldwater Valley region (unblocker)

- **Depends on:** C4
- **Owns:** `content/locations/coldwater/`, `content/regions/coldwater.json`, `content/dens/coldwater/`, `game/bosses/deep_choir/`, `game/infected/types/caller/`, `game/infected/types/cantor/`, `content/quests/coldwater/`
- **Build:** 25 locations across farms, forest and mining towns; Tanner Field; the No. 6 mine; the Choir settlement; the Caller and the Cantor; forest darkness and weather; the Deep Choir boss fight; 10 Choir jobs placed.
- **Done when:** validation, a bot crossing and boss scenarios pass; the Caller's false knock is covered by a scenario.

### D4 · The Buffer region (unblocker)

- **Depends on:** C4
- **Owns:** `content/locations/buffer/`, `content/regions/buffer.json`, `game/bosses/gavel/`, `game/hazards/military/`, `content/quests/buffer/`
- **Build:** 25 locations in the cleared zone; minefields, turret lines, searchlight grids and drone patrols; Checkpoint 9; FCA forward posts; the Gavel boss fight; 10 FCA and defector jobs placed.
- **Done when:** validation and boss scenarios pass; a bot crosses a searchlight grid by timing; mines are fair, meaning always detectable by a tested rule.

### D5 · Main story, acts 2 and 3 (unblocker)

- **Depends on:** C4
- **Owns:** `content/quests/main/`, `content/dialogue/main/`, `content/characters/`
- **Build:** the remaining 16 main story steps; the five faction leaders and other named characters; the Ostrander evidence chain; the Cauterize reveal and delay actions; Wren's arc; the region crossing gates.
- **Done when:** every quest file validates; a bot completes the main line with regions stubbed, then again as each region merges.

### D6 · Route: Paper

- **Depends on:** D4, D5
- **Owns:** `content/routes/paper/`, `game/escape/paper/`
- **Build:** the six-step chain for uniform, papers and blood sample; the Checkpoint 9 social stealth set piece with disguise rules and the blood test.
- **Done when:** a bot completes the route; the blood test outcome follows Viral Load and the sample item in a table test.

### D7 · Route: Under

- **Depends on:** D3, D4, D5
- **Owns:** `content/routes/under/`, `game/escape/under/`
- **Build:** the six-step chain for map, charges, filters and the den; the mine crawl with failing light and the collapse chase.
- **Done when:** a bot completes the route; the chase has a tested par time on each difficulty.

### D8 · Route: Signal

- **Depends on:** D1, D5
- **Owns:** `content/routes/signal/`, `game/escape/signal/`
- **Build:** the six-step chain for evidence, transmitter and power; the mast siege across the longest night; the evacuation corridor outcome that stops Cauterize.
- **Done when:** a bot completes the route; the siege budget is verified by simulation on each difficulty.

### D9 · Route: River

- **Depends on:** D2, D4, D5
- **Owns:** `content/routes/river/`, `game/escape/river/`, `game/vehicles/boat/`
- **Build:** the six-step chain for engine, fuel and Ferrymen trust; boat handling; the night run past searchlights and patrol craft, with storm and blackout variants.
- **Done when:** a bot completes the route in both variants. This item is on the cut line for 1.0.

### D10 · Route: Air

- **Depends on:** D3, D5
- **Owns:** `content/routes/air/`, `game/escape/air/`
- **Build:** the six-step chain for parts, fuel and the pilot; the overnight airfield defence; the flight out through drones as a short top-down flying sequence.
- **Done when:** a bot completes the route. This item is on the cut line for 1.0.

### D11 · Jobs, side stories and encounters

- **Depends on:** C4
- **Owns:** `content/jobs/`, `content/side/`, `content/encounters/`, `content/night_events/` (new files)
- **Build:** repeatable job templates; 15 side stories; 30 day encounters; 15 more night events, including the knock at the door; placement rules per region.
- **Done when:** every file validates; an encounter simulation shows each one can occur and none can soft-lock.

### D12 · Full item, weapon, perk and mutation set

- **Depends on:** C4
- **Owns:** new files in `content/items/`, `content/weapons/`, `content/recipes/`, `content/perks/`, `content/mutations/`
- **Build:** bring content to the 1.0 counts: 24 melee weapons, 12 mods, 15 tools, 20 consumables, 70 blueprints, 60 perks, 9 mutations, with any new effect scripts they need.
- **Done when:** counts match the plan; every perk and mutation has a unit test of its effect; the item validator passes.

### D13 · Companions and survivors

- **Depends on:** C4
- **Owns:** `game/companions/`, `content/companions/`
- **Build:** six named survivors with rescue quests; follow, wait and hide orders; roles in the hideout such as repair and watch; companion safety in sieges; their place in each route's final set piece and epilogue.
- **Done when:** a companion follows a bot across a region including rooftops; companion state round-trips through saves; each survivor's epilogue flag is set by a test.

### D14 · Art pass: regions, bosses and weather

- **Depends on:** C4
- **Owns:** new files under `assets/` and `tools/artgen/`, `game/fx/weather/`
- **Build:** tile sets, props and palettes for the four remaining regions; five boss rigs; rain, fog, storm and ash weather; key story images for epilogues; replacement of any commissioned assets delivered by then.
- **Done when:** the manifest report shows no placeholder for any shipped definition; each region has an approved golden screenshot set.

### D15 · Audio pass: music suites and full sound set

- **Depends on:** C4
- **Owns:** new files under `assets/` and `tools/sfxgen/`
- **Build:** four more region music suites; boss and set piece music; the remaining sounds to reach about 600; sound signatures for every enemy; a mix pass with loudness targets.
- **Done when:** every sound ID resolves; the loudness check passes in continuous integration; a blind test sheet lets Olli identify each infected type by sound.

### D16 · Endings and epilogues

- **Depends on:** D6, D7, D8
- **Owns:** `content/endings/`, `game/escape/endings/`
- **Build:** endings for each finished route, the Stay ending and the Ash ending; epilogue slides for every modifier combination; credits; unlocks shown after the first escape.
- **Done when:** the ending resolver test covers every combination with written text; a bot reaches each ending.

## Wave E: ship

E5 and E8 can start any time after C4. The rest start when wave D is merged.

### E1 · Balance and difficulty modes

- **Depends on:** all of D
- **Owns:** `content/balance/`, `tools/sim/reports/`
- **Build:** simulation-driven tuning of loot, damage, night budgets, Viral Load and the clock across Story, Standard, Harsh and One Life; balance reports committed per pass.
- **Done when:** simulated survival, scarcity and completion-day metrics sit inside the target bands for every mode.

### E2 · Performance and Steam Deck

- **Depends on:** all of D
- **Owns:** performance fixes across features through small pull requests, `docs/performance.md`
- **Build:** profiling of worst-case scenes; fixes to hold the frame, load and memory budgets; graphics options; Steam Deck controls, text size and default settings.
- **Done when:** the performance probe passes on every region's worst-case scene; the Steam Deck checklist is complete.

### E3 · Accessibility

- **Depends on:** all of D
- **Owns:** `game/accessibility/`
- **Build:** full remapping; hold and toggle options; aim assistance; text size and high-contrast interface; colour-independent cues; screen shake and flash reduction; captions for every sound signature; a slower game speed option.
- **Done when:** the game is completable with each option on in a bot run; every colour-coded cue has a second channel.

### E4 · Localisation

- **Depends on:** all of D
- **Owns:** `content/text/` translations, `tools/loc/`
- **Build:** a string freeze; an export and import pipeline for translators; font coverage; pseudo-localisation tests for overflow; the first languages chosen at beta.
- **Done when:** pseudo-localised golden screenshots show no clipped text; no hard-coded strings remain in a scan.

### E5 · Steam integration

- **Depends on:** C4
- **Owns:** `game/platform/steam/`, `tools/release/`
- **Build:** GodotSteam behind the `Platform` interface; 40 achievements; cloud saves; Steam Input; rich presence; depot configuration and an upload script; crash logs with an "open log folder" button.
- **Done when:** the game runs with and without Steam; achievements fire in a test harness; an upload to a private Steam branch succeeds. This needs Olli's Steamworks account.

### E6 · Onboarding and interface polish

- **Depends on:** all of D
- **Owns:** polish across `game/ui/` and feature interfaces through small pull requests
- **Build:** tutorial tuning from playtests; tooltips; an in-game field guide for infected and items; consistent icons, glyphs and transitions; a photo mode for screenshots.
- **Done when:** a first-time playtester reaches night 1 without outside help; every screen passes the gamepad-only test.

### E7 · Full-run QA and soak

- **Depends on:** all of D
- **Owns:** `tests/fullrun/`, bug fixes across features through small pull requests
- **Build:** bots that complete every shipped route on several seeds; a 12-hour soak; save compatibility tests across versions; a triage of every open bug by severity.
- **Done when:** no blocker or critical bug is open; every route completes on five seeds; the soak shows no memory growth.

### E8 · Demo build and store kit

- **Depends on:** C4
- **Owns:** `tools/release/demo/`, `docs/store/`
- **Build:** a demo build limited to Millrace; a trailer capture mode with scripted camera paths; store page text; screenshots; a press kit.
- **Done when:** the demo build passes its own full-run bot; store assets meet Steam's size list. Store capsule art is generated too, as decided on 30 December 2026.

### E9 · Replay features

- **Depends on:** all of D
- **Owns:** `game/replay/`
- **Build:** New Game Plus with carried perks and harder nights; run seeds the player can enter and share; end-of-run statistics; a route completion record.
- **Done when:** a shared seed reproduces the same regions and loot on two machines; New Game Plus starts from a finished save in a test.
