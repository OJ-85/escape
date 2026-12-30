# Escape: game plan

Plan as of 29 December 2026. The build backlog is in [backlog.md](backlog.md).

## Summary and recommendations

The recommendation is a top-down 2D game, built in Godot 4.8, for PC on Steam with Windows, Linux and Steam Deck builds. All three choices let parallel threads build, run and test the game in cloud Linux containers.

| Decision | Recommendation | Reason | Rejected alternative |
| --- | --- | --- | --- |
| Camera | Top-down 2D with three height levels: below ground, street and rooftop | Keeps line-of-sight dread and puts parkour on the rooftops. Commercial-quality 2D with strong lighting is reachable without 3D models or motion capture. | First-person 3D. It needs character art and animation that threads cannot produce or check without a graphics card. |
| Engine | Godot 4.8 stable, typed GDScript, Compatibility renderer | Free under the MIT licence, no seats or logins. One 139 MB binary runs headless. Scenes are text files that merge in git. | Unity and Unreal. Licensing, editor sign-in and multi-gigabyte installs make them poor fits for unattended containers. |
| Platform | PC first: Windows and Linux on Steam, Steam Deck Verified as a target, keyboard and mouse plus gamepad | Steam is where this genre sells. Godot exports both builds from Linux. | Consoles and macOS at launch. Both come after 1.0, and consoles need a porting partner. |

### What was checked in a cloud container

These checks ran on 29 December 2026 in the same kind of container the build threads use.

- Godot 4.8 stable downloads from GitHub releases and reports version `4.8.stable.official`.
- A script runs headless and exits with a status code, which is what unit tests need.
- A scene with a 2D light and shadow-casting walls renders to a PNG in 1.2 seconds, using software OpenGL under a virtual display. Screenshot tests are therefore possible without a graphics card.
- The GUT 9.6.1 test framework, the gdtoolkit 4.8 linter and the Godot export templates are all reachable.

Not yet exercised: a full Windows export and the Steam integration. Both are backlog items.

### The plan in one paragraph

The game has 5 regions, 5 escape routes plus a hidden ending, 12 infected types, 5 bosses and 4 factions. The backlog has one foundation item that must land first, then five waves of items that can run in parallel. The largest risk is art and audio quality, because threads can only produce generated assets. The plan handles this with a strict asset contract, so paid art and sound can replace generated assets without code changes.

Source for the release date: [Godot 4.8 release coverage, Phoronix](https://phoronix.com/news/Godot-4.8-Released).

## Vision and pillars

Escape is a top-down survival horror game about crossing a sealed, infected state on foot and getting out before the government burns it. You scavenge and run the rooftops by day, hold a barricaded hideout by night, and spend the whole game building one escape plan.

The working title is Escape. A shipping title needs a trademark check before any marketing.

### What it takes from each parent

| From the top-down dread side | From the parkour and day/night side | What is its own |
| --- | --- | --- |
| Top-down view where you only see what is in your line of sight | Fast traversal: vaults, climbs, rooftop gaps, ziplines | Rooftop traversal on three height levels in a top-down game |
| A hideout you fuel, barricade and defend at night | Night is a different, far deadlier game with better rewards | Viral Load: the infection inside you is both a power source and a doom clock |
| Sound as information and as threat | Weighty melee with weapons that wear out and take mods | An escape board: five planned ways out, each needing gear, allies and knowledge |
| No hand-holding, scarce supplies, unreliable perception | Light as a weapon and a shelter | A countdown to the state being burned, which the player can learn and delay |

The game uses its own world, names, creatures, maps and art. It shares a genre with its inspirations and copies nothing from them.

### Design pillars

1. **Daylight is a resource.** Every day is a budget of safe hours. Every decision is measured against dusk.
2. **Movement is survival.** The player is rarely stronger than the infected, but is almost always faster and higher.
3. **You only know what you see and hear.** Vision is a cone, sound is drawn on screen, and both can lie at high Viral Load.
4. **A home worth defending.** Hideouts are built by the player, and the night tests exactly what the player built.
5. **The infection is in you too.** Viral Load gives real power and takes real control. It also decides what your escape means.
6. **Escape is planned, not found.** No route opens by accident. Each one is a heist the player assembles over many days.

### Player, tone and market

- **Player character:** a utility lineworker trapped inside when the cordon closed. The job explains the climbing, the rope work and the skill with generators and lamps. Name and look are chosen by the player, and the character is not voiced.
- **Tone:** grounded and bleak small-state Americana. No jokes, sparse interface, long quiet stretches broken by panic.
- **Length:** 15 to 20 hours for a first escape. Five routes, semi-random region layouts and a permadeath mode give replay value.
- **Audience and price:** survival horror and top-down action players on PC, at a mid-price indie point of about 20 to 25 euros.
- **Rating target:** PEGI 18 and ESRB M, for violence and horror.

## World, story and escape routes

The game is set in Calder, a fictional US state sealed behind a 600-kilometre cordon called the Line. The player starts 41 days after a lab leak and has about 30 in-game days before the state is burned.

### The situation

- **The pathogen** is Pallor, lab name PX-4, engineered at Ostrander Biologics. It strips pigment from its hosts and makes them violently sensitive to light. The infected are called the Pale.
- **Light rules everything.** By day the Pale shelter in dark interiors called dens and are slow outdoors. At night they roam, hunt and climb. Ultraviolet light burns them.
- **The Federal Containment Authority (FCA)** sealed Calder on day 6 of the outbreak. The official story is that nobody inside is alive.
- **Operation Cauterize** is the FCA plan to firebomb the state. On standard difficulty it falls on game day 30. The player learns the date in region 2 and can delay it by up to 6 days through story actions.
- **If Cauterize lands**, the run ends with the Ash ending. It is a written ending, and the player can then resume from a weekly keepsake save.

### Regions

The journey runs from the middle of the state outward to the Line. Each region is assembled at the start of a new game from about 25 hand-built locations, so landmarks stay memorable while the layout changes between runs.

| Order | Region | Setting | Role in the journey | Signature play |
| --- | --- | --- | --- | --- |
| 1 | Millrace | Commuter suburb, strip malls, a school | Tutorial, first hideout, first night | Yards and fences teach vaulting. The first den teaches the dark. |
| 2 | Brennock | Dense mid-rise downtown | Main survivor settlement, the Cauterize date, route choice | Rooftop highways, ziplines and the first night hunters |
| 3 | The Stacks | River port, rail yards, refinery, the Ostrander campus | Evidence of what happened, smugglers, heavy gear | Gas leaks, cranes, power routing, long sight lines |
| 4 | Coldwater Valley | Farms, forest, mining towns | Isolation, the Choir, the mine under the Line | Almost no height. Stealth and light carry the player. |
| 5 | The Buffer | Cleared dead zone in front of the Line | Final act: turrets, drones, minefields, checkpoints | Searchlights hunt the player. Light becomes the threat. |

Regions connect through crossings such as a bridge, a rail tunnel and a spillway. Each crossing opens once through a story gate and stays open for travel in both directions.

### Factions

Each faction tracks reputation from -100 to 100. Reputation sets prices, access, jobs and whether its people shoot on sight.

| Faction | Who they are | What they want | What they offer |
| --- | --- | --- | --- |
| Holdouts | Civilians fortified in the Brennock bus terminal and smaller blocks | To outlast the cordon and get families out | Trade, safe beds, jobs, companions |
| Ferrymen | River smugglers working the port | Profit, and a way out for those who pay | Black market, forged papers, the River route |
| FCA | Soldiers and contractors at the Line and in forward posts | Keep everything in and erase the evidence | An enemy with the best gear, and a few defectors |
| The Choir | People who embraced Pallor and live in the dark | To spread what they call the quiet | Mutations, safe passage through dens, the hidden ending |

### Story spine

1. **Act 1, Millrace, days 1 to 6.** The player is trapped and alone. A radio voice called Wren teaches the rules of light and points toward Brennock.
2. **Act 2, Brennock to Coldwater, days 6 to 22.** The player learns the Cauterize date and picks an escape route. The Ostrander campus reveals that the FCA knew survivors remained and wrote them off.
3. **Act 3, the Buffer, days 22 to 30.** The player carries out the chosen route. Wren turns out to be an FCA signals officer inside the Line, and must choose a side.

Named characters carry each faction: Dr. Imre Solvay of Ostrander, Ferrymen boss Tobias “Toll” Brandt, Holdout leader Marguerite Osei, FCA Captain Dana Reyes and the Choir’s Mother Aurel. Six named survivors can join an escape.

### Escape routes

Each route is a multi-day heist tracked on an escape board in the hideout. The board shows what is needed, what is done and which faction can help.

| Route | The plan | What it needs | Final set piece |
| --- | --- | --- | --- |
| Paper | Walk out through Checkpoint 9 as an FCA contractor | Uniform and ID, forged transfer orders, a clean blood sample or Viral Load under 20% | Social stealth through the checkpoint, ending at the blood test |
| Under | Take the Coldwater No. 6 mine gallery beneath the Line | Survey map, three blasting charges, respirator filters, the mine den cleared | A crawl in failing light, then a collapse chase |
| Signal | Broadcast the Ostrander evidence from the Brennock TV mast | Three evidence items, transmitter parts, generator power, Wren’s trust | Holding the mast through the longest night until an evacuation corridor opens |
| River | Run the river blockade at night in a Ferrymen boat | Engine parts, 40 litres of fuel, Ferrymen reputation, a storm or a searchlight blackout | A night boat run past searchlights and patrol craft |
| Air | Repair the medevac helicopter at Tanner Field | Rotor part, avionics, aviation fuel, a living pilot | Holding the airfield overnight, then flying through drones |

The hidden ending, Stay, opens at 100% Viral Load with the Choir. The player does not leave.

Three modifiers change every ending. Leaving with Viral Load at 50% or more carries Pallor outside. Each saved survivor adds to the epilogue. Cauterize either lands, is delayed or is stopped, and only the Signal route can stop it.

Paper, Under and Signal are the minimum for version 1.0. They cover social stealth, exploration and siege play. River and Air are the cut line if the schedule slips.

## Core loop and systems

One in-game day lasts 24 real minutes: 14 of daylight, 2 of dusk, 7 of night and 1 of dawn. A 30-day run is therefore about 12 hours of play. All numbers below are starting values for balancing, kept in data files.

### The day loop

1. **Dawn.** Count the night’s damage, collect night rewards and update the escape board.
2. **Day.** Scavenge, explore, run faction jobs, clear dens and trade.
3. **Dusk.** Get home, fuel the generator, barricade and set traps. Or choose to stay out.
4. **Night.** Hold the hideout through a siege, or go out for double experience and night-only loot.

### Movement and traversal

- **Controls:** analogue movement with mouse aim, or twin-stick on a gamepad. World scale is 32 world units to 1 metre.
- **Speeds:** walk 2.5 m/s, jog 4.5 m/s, sprint 6.5 m/s. Sprint drains 8 stamina per second from a pool of 100.
- **Moves:** vault, slide, climb a pipe or ladder, mantle a ledge, jump a rooftop gap of up to 4 metres, ride a zipline, roll out of a drop, shove.
- **Late unlocks:** a grapple line with 12 metres of reach, and a 5.5-metre gap jump.
- **Height levels:** below ground, street and rooftop. Characters fight and collide only on their own level. Sound and light cross levels at reduced strength.
- **Flow:** chained moves without stopping build Flow in three tiers. Each tier cuts stamina cost by 10% and raises Agility experience.

### Senses: sight, sound and light

- **Sight** is a 110-degree cone reaching 14 metres by day. At night it reaches only as far as the player’s light.
- **Outside the cone** the world is drawn from memory in grey, and no creatures are shown.
- **Sound** is a gameplay object. Every action has a noise radius: walking 3 metres, sprinting 9, a door kick 12, a generator 15, a gunshot 45.
- **Sounds the player cannot see** are drawn as ripples showing direction and loudness. The Pale investigate noise.
- **Light** reveals and betrays. A torch lets the player see at night and lets everything else see the player.

### Combat

- **Melee** has light, heavy and charged attacks, a shove, a dodge and a block. Hits land with hit-stop and stagger. Leg damage turns walkers into crawlers.
- **Weapons wear out.** Each has durability and two mod slots, for example a shock coil, a burn wrap, a serrated edge or a UV strip.
- **Firearms are rare and loud:** pistol, shotgun, hunting rifle, flare gun, plus a quiet crossbow.
- **Throwables:** bottle for distraction, firecrackers as a lure, petrol bomb, pipe bomb, UV flare.
- **Stealth:** takedowns from behind and drop attacks from rooftops.
- **Wounds:** bleeding needs a bandage, a fracture needs a splint, and a bite adds Viral Load.
- **Pacing targets:** a basic infected dies to 3 light hits from a mid-tier weapon. The player dies to 4 to 6 basic hits.

### Viral Load

Viral Load runs from 0 to 100% and replaces hunger and thirst as the long-term pressure. Food and water are healing and buffs, with no meters.

| Viral Load | State | Gains | Costs |
| --- | --- | --- | --- |
| 0 to 24% | Clean | Full trade and trust | None |
| 25 to 49% | Attuned | Sense the Pale through walls within 6 metres | False sound ripples begin |
| 50 to 74% | Kin | Sight in dim light, faster stamina recovery, basic infected ignore the player until provoked | Daylight glare, phantom figures, worse prices |
| 75 to 99% | Turning | Strong melee and full night sight | Daylight damage, lower maximum health, most traders refuse |
| 100% | Lost | The Stay ending if allied with the Choir | Otherwise death |

- **It rises** from bites (8 points), den air without a respirator, gas from burst infected, tainted supplies and Choir rites.
- **It falls** from suppressant doses (25 points each, scarce) and from sleeping under UV lamps (3 points a night).
- **Mutations:** at each threshold the player picks one of three mutations, active while Viral Load stays above that threshold.

### Hideouts and the night

- **Claiming:** clear a marked building, secure its doors and it becomes a hideout. There are two per region.
- **Fittings:** generator, UV lamps, barricades, traps, a four-tier workbench, stove, bed, storage, radio and the escape board.
- **Power:** fuel in litres becomes generator hours. Lamps, the workbench and the radio all draw power, and the generator makes noise.
- **Heat:** noise, kills and light near home raise the hideout’s Heat from 0 to 100 during the day. Heat sets the size of the night’s siege.
- **Night director:** a spawn budget built from day number, region, Heat and Viral Load. It probes the weakest entrance and plays events.
- **Night events:** a power cut, a heavy at the door, a hunter on the roof, or a survivor knocking who may not be a survivor.
- **Sleep** is the save point and is only possible when the hideout is quiet.

### Crafting, loot and trade

- **Materials:** nine types, which are scrap, wood, cloth, chemicals, electronics, tape, blades, fuel and bloom. Bloom is harvested from the Pale at night.
- **Crafting:** blueprints are found or bought. Basics are crafted in the field and the rest at a workbench of the right tier.
- **Inventory:** a slot grid starting at 6 by 4, with a four-slot hotbar. There is no weight.
- **Trade** is barter by item value, shifted by faction reputation. There is no currency.
- **Loot** is seeded per run, grows scarcer toward the Line and has a night-only tier.

### Progression, death and modes

- **Skills** grow through use in three trees of 10 levels: Agility from traversal, Force from combat, Wits from crafting, scavenging and stealth.
- **Perks:** each level offers a choice of two perks, for 30 picks from 60 perks. Night doubles all experience.
- **Death:** the player wakes at the last hideout slept in, at the next dawn. The backpack stays at the place of death until the next death.
- **Modes:** Story, Standard, Harsh and One Life, which is permadeath. An Open Clock option removes the Cauterize deadline.

## Content scope

Version 1.0 targets the content budget below. Every item is a data file, so content threads add files and do not touch engine code.

| Content | Count for 1.0 | Notes |
| --- | --- | --- |
| Regions | 5 | Each with its own tiles, palette, music suite and hazards |
| Locations | 125 | 25 per region: 8 landmarks and 17 smaller sites |
| Hideouts | 10 | 2 per region |
| Dens | 15 | 3 per region, one of them the boss den, except in The Buffer, whose boss stands in the open |
| Infected types | 12 | Listed below |
| Human enemy types | 6 | Scavenger with a club, scavenger with a gun, Choir acolyte, FCA trooper, FCA drone, FCA turret |
| Bosses | 5 | One per region |
| Melee weapons | 24 | Four tiers of six |
| Ranged weapons | 5 | Pistol, shotgun, rifle, crossbow, flare gun |
| Throwables | 5 | Bottle, firecrackers, petrol bomb, pipe bomb, UV flare |
| Weapon mods | 12 |  |
| Tools and gear | 15 | Torch, respirator, lockpicks, binoculars, grapple line and others |
| Consumables | 20 | Medical, food, suppressant, batteries, fuel |
| Blueprints | 70 |  |
| Perks and mutations | 60 and 9 |  |
| Main story steps | 22 |  |
| Route quest chains | 5 | About 6 steps each, plus one final set piece each |
| Faction jobs | 40 | 10 per faction, mixing written jobs and repeatable templates |
| Side stories | 15 |  |
| Named characters | 30 | Six of them can join an escape |
| Night events | 20 |  |
| Day encounters | 30 |  |
| Written text | About 60,000 words | English at launch. Other languages are decided at beta. |
| Music | About 60 minutes | Five region suites with layers for night, chase and siege |
| Sound effects | About 600 |  |
| Achievements | 40 |  |

### Infected roster

| Type | Behaviour | Counter | First seen |
| --- | --- | --- | --- |
| Husk | Slow and numerous. Dormant in dens by day. | Any weapon, or avoidance | Millrace |
| Sprinter | Freshly turned and fast. Vaults low obstacles. | Height, doors, leg hits | Millrace |
| Crawler | Hides under cars and in grates. Grabs ankles. | Watch the ground, light | Millrace |
| Shrieker | Screams to pull every infected in earshot | Kill first, or stay unseen | Millrace |
| Bloater | Bursts into gas that raises Viral Load | Range, respirator | Brennock |
| Lurker | Clings to den ceilings. Visible only inside a light beam. | Sweep with the torch | Brennock |
| Nightjar | Night apex hunter. Climbs to rooftops and hunts in packs. | UV light, flight, late-game weapons | Brennock |
| Spitter | Ranged acid that eats barricades and durability | Cover, close the distance | The Stacks |
| Brute | Armoured mass that breaks doors and walls | Traps, fire, stamina play | The Stacks |
| Drift | A horde of 20 to 60 moving as one body at night | Do not fight it. Divert it with noise. | The Stacks |
| Caller | Imitates voices and knocks to draw the player out | Check before opening | Coldwater Valley |
| Cantor | Hums to strengthen nearby infected and raise Viral Load | Break line of hearing, kill it first | Coldwater Valley |

### Bosses

| Region | Boss | Arena |
| --- | --- | --- |
| Millrace | The Den Mother | A school gym in the dark, fought with breaker switches |
| Brennock | The Roost | A Nightjar pack and its alpha across a parking structure roof |
| The Stacks | The Foreman | A refinery floor with gas valves and a moving crane |
| Coldwater Valley | The Deep Choir | The mine den, fought with failing light and sound |
| The Buffer | Gavel | An FCA hunter drone and its ground team in a minefield |

## Art and audio

Art and sound are generated inside the repository by scripts and shaders. They follow a contract that lets paid assets replace them file for file, with no code changes.

### Visual direction

- **Light-led.** Most of the screen is darkness, memory-grey or what a light reveals. Lighting, shadow and weather shaders carry the mood.
- **Palette.** Muted and desaturated, with one accent per region. Violet always means UV safety, bone white always means infection, and red is reserved for damage.
- **Characters** are top-down cut-out rigs with separate head, torso, arms, legs and weapon. Motion mixes keyframes with procedural lean, recoil and limb reach.
- **Readability.** Every enemy type has a distinct silhouette and sound at normal zoom.
- **Scale.** The camera shows about 30 by 17 metres. Art is authored at 128 pixels per metre so it stays sharp at 4K.
- **Screen effects.** Film grain, vignette, region and time-of-day colour grades, rain, fog, heat haze, lasting blood and footprints.
- **Interface.** A sparse display. The map is an annotated paper road map, the inventory is a laid-out backpack and the escape board is a corkboard.

### How each asset type is made in a container

| Asset | Made with | Replaceable by |
| --- | --- | --- |
| Sprites and tiles | Python generators and hand-written SVG in `tools/artgen`. Outputs are committed, so builds do not need Python. | Painted sprites of the same name, size and pivot |
| Animation | Godot animation tracks on cut-out rigs, plus procedural motion | Hand animation on the same rig, or frame sheets |
| Lighting | Godot 2D lights and occluders, with normal maps generated from height maps | Hand-painted normal maps |
| Effects | Particle systems and canvas shaders | Not expected to need replacing |
| Sound effects | Synthesis and layering scripts in `tools/sfxgen`, plus openly licensed recordings | A sound designer’s files under the same IDs |
| Music | Generated dark ambient stems, layered in the engine by intensity | A composer’s stems in the same layer layout |
| Voice | None in 1.0. Radio speech is processed noise with subtitles. | Recorded voice after launch |
| Fonts | Fonts under the Open Font License | Any licensed font |

### Audio direction

- **A quiet mix.** Silence is the default, so every sound carries information.
- **Sound signatures.** Each infected type can be identified by ear before it is seen.
- **Adaptive music** has four layers: explore, tension, chase and siege. At night, ambience replaces melody.
- **Occlusion.** Walls and height levels muffle sound with a low-pass filter. Interiors, sewers and the mine have their own reverb.

### Asset contract

- Every asset has an ID and a manifest entry with path, size, pivot, licence and origin.
- Code refers to asset IDs only and never to file paths.
- A licence ledger lists every third-party file. The build fails if an asset has no ledger row.
- Origin is one of generated, licensed or commissioned, so replaced assets can be tracked to 100%.

### Where generated assets stop

Generated assets can reach a coherent, stylised look that is good enough for a public demo. They are unlikely to match hand-made work for hero characters, creature animation, themed music and store art. At the vertical slice gate Olli decided to commission nothing: all art and sound stays generated (30 December 2026).

## Technical architecture

The game is one Godot 4.8 project in typed GDScript. Every feature lives in its own folder and talks to the others only through a small set of shared contracts.

### Stack

| Layer | Choice | Note |
| --- | --- | --- |
| Engine | Godot 4.8 stable | Pinned by a download script with a checksum |
| Language | GDScript with static typing | Untyped declarations fail the lint step |
| Renderer | Compatibility (OpenGL 3.3) | Runs on software rendering in containers and on low-end hardware |
| Tests | GUT 9, vendored in `addons/gut` | Runs headless |
| Lint and format | gdtoolkit 4.8 | `gdlint` and `gdformat` |
| Tools | Python 3.12 | Art and sound generators, content validators, map compiler |
| Continuous integration | GitHub Actions on Linux | Lint, import, tests, screenshots, exports |
| Store layer | GodotSteam behind a `Platform` interface | A null implementation lets the game run without Steam |

### Project layout

```text
project.godot      owned by Foundation, changed only by integration items
game/
  core/            contracts: events, components, registries, save, clock, rng
  player/ traversal/ senses/ combat/ infected/ humans/ director/
  hideout/ items/ crafting/ loot/ trade/ quests/ dialogue/ factions/
  progression/ viral/ world/ worldgen/ ui/ audio/ fx/ platform/
  ...              one folder per feature; the backlog names each item's folders
content/           data only: items, enemies, loot, perks, quests, dialogue,
                   text, and locations/<region>/
assets/            generated/ licensed/ commissioned/ manifest/
tests/             unit/<feature>/ scenario/ golden/
tools/             artgen/ sfxgen/ mapc/ validate/ bot/ ci/
docs/              plan, backlog, contracts, decisions
```

### Shared contracts

The Foundation item builds these before any feature work starts. Features depend on the contracts and never on each other’s internals.

- **Events.** One signal bus per domain, such as `Events.combat` and `Events.world`. Each domain is its own file, so new signals do not collide.
- **Components.** Entities are scenes composed from `HealthComponent`, `Hitbox`, `Hurtbox`, `NoiseEmitter`, `LightSensor`, `LevelBody`, `Interactable` and `Saveable`.
- **Content registries.** `Content.items`, `Content.enemies` and the rest find definitions by scanning `content/`. Adding content means adding a file, with no central list to edit.
- **Definitions.** Content is JSON checked against schemas and loaded into typed resources such as `ItemDef`, `EnemyDef`, `LootTable`, `QuestDef` and `PerkDef`.
- **Map blueprints.** Locations are text files: one character grid per height level plus a legend. The `mapc` tool compiles and validates them into scenes.
- **Save.** Each `Saveable` returns and accepts a dictionary under a stable ID. Saves are versioned, migrated and written atomically.
- **Clock.** `GameClock` is the single source of time of day. Tests can fast-forward it.
- **Randomness.** Named seeded streams such as `Rng.stream("loot")` make every run reproducible from one seed.
- **Flow.** A game state machine covers boot, menu, loading, playing, paused and ending.
- **Text.** Every player-facing string is a translation key, in one CSV file per feature.
- **Debug.** A console, cheat commands, overlays for navigation, noise, sight and the night budget, and one sandbox map per feature.

Map blueprints matter most for parallel content work. Threads can write, diff, review and validate a location as text, without opening an editor.

### Performance budgets

| Budget | Target |
| --- | --- |
| Frame rate | 60 frames per second at 1080p on a Steam Deck |
| Active characters | 150 with full behaviour, the rest simulated as counts |
| Shadow-casting lights on screen | 12 |
| Region load time | Under 10 seconds |
| Memory | Under 2 GB |

### Testing

Threads cannot feel whether the game is fun, so tests cover everything that can be measured and people cover the rest.

1. **Unit tests** for the logic of every feature. Required on every pull request.
2. **Scenario tests.** A scripted bot plays a seeded scene headless and the test asserts the outcome, for example surviving night 1 behind barricades.
3. **Golden screenshots.** Fixed scenes are rendered under a virtual display and compared with a tolerance, to catch lighting, shader and interface regressions.
4. **Balance simulations.** Hundreds of seeded days run headless at full speed and write metrics to CSV.
5. **Full-run bot.** Before each milestone gate, a bot plays the critical path of every finished escape route.
6. **Human playtests.** Each gate ends with a build for Olli and a short list of questions about feel, fear and clarity.

### Build and release

- Pull requests run lint, import with warnings as errors, unit tests, fast scenarios and golden screenshots.
- The main branch also produces Linux and Windows builds, runs every scenario and runs a nightly balance simulation.
- Work happens on short-lived branches merged by squash. The main branch always runs.
- Steam release covers Windows and Linux depots, Steam Input, cloud saves, achievements and the Steam Deck checklist.

## Rules for parallel threads

Parallel threads stay out of each other’s way through three things: folder ownership, frozen shared contracts and content that is added as new files.

1. **One item, one owner, one set of folders.** Each backlog item lists the paths it owns. A thread edits only those paths.
2. **Shared files are frozen after Foundation.** These are `project.godot`, `game/core/`, `addons/`, `.github/`, `tools/ci/` and `docs/contracts/`.
3. **Contract changes go first and alone.** A thread that needs a shared file changed opens a small pull request touching only shared files. It merges before the feature work, one contract change at a time.
4. **Add files, do not edit lists.** Content, signals, tests, text and interface widgets are all registered by adding a file.
5. **Plug in through extension points.** A feature attaches to the player, the display, the world or the workbench by adding a registration file under `content/extensions/`. It never edits another feature’s scene.
6. **Depend on contracts, not on neighbours.** If a dependency is not merged yet, the thread builds against the contract in its own sandbox map.
7. **One scene file has one owner.** Text scenes merge poorly when two threads edit the same one.
8. **Names are fixed by Foundation.** Physics layers, input actions, audio buses and groups are declared once. Godot allows 32 physics layers, so new ones are a contract change.
9. **IDs carry their domain,** such as `item.pipe_wrench` and `enemy.husk`. Script class names carry a feature prefix so global names cannot clash.
10. **Keep pull requests small.** Aim for under 800 changed lines, merged at least daily, rebased on the main branch and squashed.

### Definition of done for every item

- Unit tests cover the logic, and gameplay features add at least one scenario test.
- Lint, import, tests and golden screenshots pass in continuous integration.
- A sandbox map shows the feature working on its own.
- `docs/features/<feature>.md` explains how it works, its tunable values and its debug commands.
- All player-facing text uses translation keys, and every new asset has a manifest entry.
- Tunable numbers live in data files, not in code.

### Advice on running the waves

- Start a wave only after the gate before it has merged.
- Run at most six threads at once to begin with. The limits are the merge queue, build minutes and the attention needed to review gate builds.
- Inside a wave, start the items that unblock the most others first. The backlog marks these.
- Olli has given permission to merge at any time, so threads merge their own pull requests once checks pass.

## Milestones and gates

The build runs through six phases. Each ends at a gate that must pass before the next phase starts, and gate C4 is the main decision point.

| Phase | Items | Purpose | Gate at the end |
| --- | --- | --- | --- |
| Foundation | 1, runs alone | Pinned engine, build checks and every shared contract | F1: fresh setup and tests pass, Linux and Windows builds work |
| Wave A: core systems | 11 in parallel | Player, world, sight, combat, infected, items, interface, audio, saves, art, tests | A12: first playable room, first build for Olli |
| Wave B: game systems | 15, 13 in parallel at the start | Parkour, weapons, stealth, hordes, hideout, crafting, Viral Load, quests, regions | B: every system merged with its own sandbox and scenario test |
| Wave C: vertical slice | 3 in parallel | Millrace from the first minute to the first boss, at final quality | C4: playtest build, go or no-go, commissioning decision |
| Wave D: full production | 16, 10 in parallel at the start | Four more regions, the main story, five escape routes, endings, full content | D: content complete, a bot finishes every shipped route |
| Wave E: ship | 9 in parallel | Balance, performance, accessibility, localisation, Steam, QA, demo | E: release candidate, then version 1.0 |

Gate C4 delivers the playable Millrace slice. It decides whether full production starts and what art and audio to commission.

### What each gate requires

| Gate | What must be true | What Olli receives |
| --- | --- | --- |
| F1 | A fresh container sets up and passes tests in under 10 minutes. Linux and Windows builds work. | The contract pages to skim. Nothing to play yet. |
| A12 | One room where movement, sight, combat, infected, loot, sound and saving work together | A first rough build and questions on movement, hits and sight |
| B | All 15 systems merged, each with a sandbox map and a scenario test | Sandbox builds on request |
| C4 | A bot plays days 1 to 6 on three seeds with no blocker, at 60 frames per second | Windows and Linux playtest builds, a question sheet and the decisions listed under risks |
| D | Content counts are met and a bot finishes every shipped route | A full-game alpha build |
| E | No blocker or critical bug is open and every budget is met | A release candidate |

### Dates

The plan sets no calendar dates yet, because the speed of parallel threads on this project is unknown. The time from F1 to A12 will show the real merge rate, and dates for the later gates should be set then.

## Backlog

The backlog has 57 items: one foundation item, then five waves that each end at a gate. The full list, with dependencies, owned paths and completion checks for every item, is in [backlog.md](backlog.md).

## Risks and open decisions

The two risks most likely to decide whether this reaches commercial quality are asset quality and game feel. Neither can be fully solved by threads working alone.

### Risks

| Risk | Why it matters | Response in the plan |
| --- | --- | --- |
| Art and audio fall short | Threads can only generate assets with scripts. Hero characters, creature animation, music and store art are where this shows. | The asset contract allows file-for-file replacement. Olli chose on 30 December 2026 to keep everything generated, so quality has to come from better generators. |
| Fun and feel cannot be tested by threads | Tests can prove a hit lands. They cannot prove it feels good or that a night is frightening. | Gates A12 and C4 each deliver a build to Olli with a question sheet. Outside playtesters join from C4. |
| Scope is large | Five regions and five routes is a big game for any team. | River and Air are a named cut line. C4 is a go or no-go point before full production. Content is data, so cutting is cheap. |
| Top-down parkour may not read well | Height is hard to show from above. The idea is the game’s main hook. | B1 starts first in wave B. If it fails at C4, the fallback is two levels with simpler climbing. |
| Parallel threads collide | Shared scenes and settings files merge badly. | Frozen contracts, folder ownership, extension points and an integration gate after waves A and C. |
| Scenes written without the editor | Threads cannot open the Godot editor to place things by hand. | Locations are text blueprints compiled and validated by a tool. Screenshot tests show the result. |
| Lighting cost on handhelds | Many shadow-casting lights can break the frame budget. | A budget of 12 lights, tested in A3, with performance checks in every gate. |
| Closeness to the inspirations | The pitch names two existing games. | Original world, names, creatures, maps and art. The shipping title gets a trademark check. |

### Decisions for Olli

None of these block the build threads. Work continues on the recommendation in each row until told otherwise.

| Decision | Recommendation | Needed by |
| --- | --- | --- |
| Camera, engine and platform | Top-down 2D, Godot 4.8, PC on Steam | Now. Foundation will start on these. |
| Commissioning art, music and sound | Decided on 30 December 2026: commission nothing, keep all art and sound generated | Done |
| Steam account | Olli opens a Steamworks account and app. Threads cannot do this. | Before E5 and E8 |
| Release shape | A free Millrace demo first, then 1.0. Early Access is possible once two regions are done. | Gate C4 |
| Game title | Keep Escape as the working title and pick the shipping title before the store page | Before E8 |
| Launch languages | English at launch, others chosen from demo wishlist data | Before E4 |
| The Cauterize deadline | On by default in Standard, with the Open Clock option for players who dislike timers | Gate C4, after playtest |

### Steam’s rules on generated content

Steam asks developers to disclose generated art, audio and text that ships in a game or its marketing. Generated code is outside that requirement. Any generated assets and writing that remain at launch must therefore be declared on the store page.

Source: [PC Gamer on Steam’s updated disclosure form, 16 January 2026](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/).
