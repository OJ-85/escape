# Stealth

Being noticed, hiding, drawing enemies away and being searched for. Try it with `make run ARGS="--sandbox=stealth/gate"`, then `infected spawn husk 2` in the console.

## Rules

They hold for infected and human enemies alike, until one hunts the player. Machines such as drones see by them, but do not hear or search. From then on its own feature decides alone what it sees.

- **Being noticed** takes `notice_seconds` of the enemy, longer at a distance. How far it sees depends on the player's visibility, which the senses feature works out from light, movement, weather and crouching.
- **Crouching** (hold `crouch`) is slow, quiet and harder to see. It also lets the player walk right up to somebody's back; one who stands is felt at arm's length.
- **Low cover,** such as a car or a fence, hides whoever crouches close behind it, unless the enemy stands right at it.
- **Noises of the player** make enemies come and look, and leave them surer that somebody is there. Noise alone never makes them certain.
- **Lures:** a bottle or firecrackers draw everybody in earshot who is not hunting. While it lasts they notice the player more slowly, and go back to look again. People come too, although they ignore other small noises.
- **The search:** an enemy that loses the player goes to where it saw them last, then looks in more places near by, rather onwards than back and best of all out of its sight. For a while it notices faster.
- **Who does not search:** ambushers, which go home, and types with one of the tags in `search.never`, which follow orders or a pack.

### Takedowns

- **From behind:** `interact` kills an enemy that does not know the player is there, almost without a sound. Sleepers can be taken from any side. It takes a moment, in which the player cannot move. Pain makes the player let go, and then the victim knows.
- **From above:** dropping off a roof onto an enemy kills it if it was unaware, and otherwise hurts and staggers it. Either way it breaks the fall. The landing is loud.
- **Not everybody:** types with a tag in `takedown.never`, such as the Brute, are only hurt by a drop. Machines cannot be taken down, and people who are no enemies are left alone.
- Each one gives experience for Wits.

## On screen

A diamond over an enemy fills as it grows surer. Red with a stroke means that it hunts, empty with a dot that it searches. An arc around the player points to one that sees them from outside their own sight. An eye at the feet of a crouching player opens with their visibility. 

The setting `setting.interface.awareness` says when. By default (`auto`) enemies get marks and arcs only while the player crouches, or all the time on Story difficulty. `always` and `never` do what they say. The chase music and the sound of being noticed wait until the player has seen a hunter or it is close (`music.felt_m` in `content/tuning/audio.json`), so they give nobody away.

## Parts

| Part | Job |
| --- | --- |
| `StealthCrouch` | Crouching, in the `player` slot. `StealthCrouch.of(player).is_sneaking` |
| `StealthSystem` | One per world. Gives every enemy a watcher, and passes on noises. |
| `StealthWatcher` | One enemy: mood, distraction and search, the same for infected and humans |
| `StealthSense` | The rules of noticing |
| `StealthInfectedPerception`, `StealthHumanSenses` | Take the place of `Infected.perception` and `HumanUnit.senses`, and add the rules |
| `StealthSearch` | Where to look next |
| `StealthTakedown` | Takedowns and drop attacks, in the `player` slot. Has the signals `finished` and `interrupted`. |
| `StealthMarks` | What is on screen |

## For other features

- **What somebody makes of the player:** `StealthSystem.current(tree).watcher_of(enemy)`, then `mood()`, `awareness()` or `is_hunting()`.
- **Grass and perks:** `SensesSystem.set_visibility_modifier`, and factors on `NoiseEmitter.radius_scale`.
- **A new lure:** add its noise to `distraction.noises` with the seconds it holds attention.
- **New enemies** need nothing. Do not keep `perception` or `senses` in a variable that lives long, because they are replaced in the first frame.

## Tuning

`content/tuning/stealth.json`

| Value | Meaning |
| --- | --- |
| `crouch.speed`, `noise`, `visibility`, `attention` | what is left of each while crouching. `attention` is how fast one is noticed. |
| `notice.far_share` | how fast one is noticed at the edge of sight |
| `notice.touch_m` | where an enemy feels somebody behind it |
| `cover.near_m`, `cover.look_over_m` | how close the player must be to low cover, and how close an enemy sees over it |
| `noise.awareness`, `noise.limit` | certainty from a noise at full loudness, and the most that noise can give |
| `distraction` | share of attention left, and the lures |
| `search` | places, their distance and spread, and how long and how much more wary |
| `takedown` | reach, length, how far off its back and off the player's aim it works, and the most awareness a victim may have |
| `drop` | reach around the landing, and the blow to one that is aware or too big |
| `marks` | size and timing of what is on screen |
| `detection_times` | seconds until an enemy is certain, by distance, hour and stance. -1 is never. A scenario measures each row, so correct the rows when you change numbers. |

## Debug

`stealth` lists every enemy's mood and certainty, and from how far it would see the player now.
