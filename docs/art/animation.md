# Animation

What "commercial level" means here, and how to get there. Clips are listed in [clips.csv](clips.csv).

## The way it is done

Characters become **frame animation photographed from 3D bodies.** A script builds the body in Blender, a skeleton moves it, and a camera straight above takes every frame with its colours, slopes and shine. Limbs then turn, bend and get shorter by themselves, light falls right on them in every pose, and new clothes need no new movement.

Tried on 2026-12-30 in a cloud container without a graphics card: `pip install bpy` (5.3.1, 1.1 GB with its environment) builds, rigs and renders without a display, at 0.33 seconds for a frame of 192 by 192 pixels with 16 samples. The [ART-07 proof](../features/art_proof.md) measures the player and Husk on the software renderer. Olli approved the look, movement and size on 2026-12-31. Keep the existing puppets for movements outside the current pack.

What must hold for the engine side (ART-05):

- **`ArtRig` keeps its calls:** `play`, `swing`, `draw_back`, `lower_swing`, `delay_swing`, `finish_swing`, `set_stance`, `set_only_gait`, `show_state`, `wear`, `take_off`, `become`, `flinch`, `hold`, `socket`, `release`. Features do not notice which kind of body they have, and both kinds work side by side until the last one is replaced.
- **Layers:** legs, body with arms, and head are separate sheets. Legs follow the way walked, the body the aim, and heads and clothes mix as they do today.
- **Sockets:** each frame knows where both hands, the head, the mouth, the back and the feet are, with angle and height. Weapons stay pictures of their own, held at a socket, in front of or behind the body.
- **A blow lands on its strike frame** at the time the game decides. The game stretches the parts before and after it.
- **Gaits run on distance,** so feet stay where they are put.

## The bar

A clip is done when all of this is true. ART-06 measures the first five.

| Rule | Measure |
| --- | --- |
| Feet do not slide | under 3 cm while planted, at every speed of the body |
| Loops close | the step from the last frame to the first is no larger than the others |
| Blows land | the hand or weapon is furthest within 0.05 s of the damage, as `check_swings.py` asks |
| No pops | between any two clips that follow each other, no joint jumps more than 6 cm in a frame |
| Rate | 24 frames per second for movement and blows, at least 12 for slow idling |
| Anticipation | a wind-up that can be read before the blow, and longest for the most dangerous |
| Weight | hips lead, shoulders and head follow, hands come last. Heavy bodies stop late. |
| Overshoot | arms, clothes, hair, straps and packs settle after the body does |
| Asymmetry | nothing alive mirrors itself. The infected have a bad side. |
| Silhouette | who it is and what it does can be told from a black shape at 45 pixels |
| Difference | two of a kind side by side do not move in step, and never die in the same pose |

**Each body has one idea** that all its clips share. Write it down before the first key:

| Body | Idea |
| --- | --- |
| Player | a line worker: economical, tired, always one hand ready |
| Husk | pulled forward by the hands, the legs arrive later |
| Sprinter | falls and catches itself, over and over |
| Crawler | arms do everything, the rest is luggage |
| Shrieker | folded around its ribs until it opens |
| Lurker | too many joints, still until it is not |
| Spitter | leads with the throat |
| Bloater | carries itself like a full bucket |
| Brute | slow to start and slower to stop |
| Nightjar and the alpha | a cat on a roof edge |
| Caller | a person, nearly |
| Cantor | sways to its own hum |
| Den Mother | drags her nest with her |
| Foreman | a man at work who will not stop |
| Deep Choir | eleven people who disagree about where to go |

## The words in the list

| Mode | Means |
| --- | --- |
| `loop` | runs on time until something else takes over |
| `gait` | runs on distance |
| `once` | plays through and gives way |
| `strike` | plays through and has a strike frame |
| `hold` | plays through and stays on the last frame |
| `paired` | two bodies in one clip, locked together at their feet. Render both halves in one scene. |

`seconds` is the natural length, and the game may stretch it. `exists_today` says that the puppet has a clip of that name, which the new one replaces. A clip that nothing plays yet needs a line of code in the feature that knows when: its item owns that. If the game has no such moment at all, make the clip and leave it for the review at the wave's gate. Do not invent rules of play for it.

## Where the data goes

`content/rigs/<name>.json` gains `"frames"`, the ID of its sheet `sheet.rigs.<name>`, and `"clips"`, a list with `name`, `mode`, `fps`, `frames`, `strike`, `stride_m` and `sockets`. The renderer writes both, nobody types them. `tools/art/status.py` counts a clip as done when it is in that list.

## Limits

Approved at ART-07. Treat the size limits below as ceilings. The [measured proof](../features/art_proof.md) puts more precise limits on how much animation fits. Use decimal MB and count both sets of textures in today's downloads.

| What | Ceiling |
| --- | --- |
| Pictures of bodies in graphics memory at once | 350 MB on a computer, 150 MB in the browser with sheets of half size |
| Download | at most 150 MB more for the full game, 30 MB more before the browser version starts |
| 150 bodies on screen | no slower than the puppets, see [performance.md](../performance.md) |
| Loading a region | under 10 seconds |

So load only bodies that a region can show, cut empty borders off frames, store each frame once, and keep slow idling at 12 frames. Clothes are rendered only for the clips that their wearers play.


### Approved release cut

The [scope table](proof_scope.csv) marks the first 30 clips for the current pack. It keeps both proof bodies, adds the missing traversal movements and limits the two releases to 671 new frames each. Recheck at 24 MB of additional browser download. That leaves 6 MB for other changes before the limit. Charge new paintings against it too.

At the measured density, cap the resident set at 1,200 full-size frames or 2,000 half-size frames. This allows about 313 MB or 130 MB of sheets, leaving room for variation. Check actual bytes first, especially with larger enemies or extra clothes. Aim for under five seconds to load Millrace before adding any optional sheets.

The next 76 clips would require separate exports and eviction of unused sheets. Keep the remaining 466 deferred. The full inventory stays in [clips.csv](clips.csv) for tracking, including the work that would remain on puppets. No backlog item is signed off by this cut.
