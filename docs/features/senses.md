# Sight, light and day-night

What the player can see, how bright the world is, and how lit everything in it is. The code is in `game/senses/` (sight and measuring) and `game/fx/lighting/` (what makes and draws light).

## For other features

| You want | Use |
| --- | --- |
| How lit an entity is | `LightSensor.of(entity).exposure` and `.uv`. Written for every sensor in a world. |
| How lit a place is | `SensesSystem.current(tree).light_at(point, level)`: exposure in `x`, ultraviolet in `y` |
| How visible the player is, 0 to 1 | `SensesSystem.current(tree).visibility`, and the signal `player_visibility_changed` |
| Crouching, grass or perks that hide the player | `set_visibility_modifier(&"crouch", 0.6)`. Set it to 1 to remove it. |
| Whether the player sees something | `player_sees(entity)` |
| Night vision, or shorter sight | `field.night_vision` (0 to 1) and `sight_scale` on the `SensesSystem` |
| A lamp, fire or UV tube | a `WorldLight` node. Set `radius_m`, `brightness`, `uv`, `cone_degrees`, `flicker`. |
| A dark room or den | an `InteriorShade` node with `size` and `daylight`. Do not overlap two. On a map, use a `room` marker. |
| Rain and fog | `LightingSystem.current(tree).set_weather(fog, rain)`, and the signal `weather_changed` |
| The torch | `TorchLight.of(player)`: `switch(on)`, `available`, and the signal `switched` |

Lights and shades follow the `LevelBody` of the entity they are in, and are on the street without one. A plain `PointLight2D` counts for exposure when it is in the group `light_source`.

The player's facing is the global rotation of the player's root.

Things to know:

- **Do not add a `CanvasModulate`** to a map. The ambient light owns the one there is.
- **Creatures** are the members of `infected` and `human`. They are hidden through `modulate.a` of their root, so leave that value alone.
- **Walls** should set their occluder's `cull_mode` so that only their far side casts the shadow. Otherwise light never falls on the wall itself. `senses_sandbox.gd` shows it.
- **Sandboxes keep a plain picture**, so that this feature does not change the screenshots of others. Light is still measured. To see darkness and memory in a sandbox, put its root in the group `senses_presented`, or type `senses on`. Any other world is always presented.

## How it works

**Sight.** `SightField` is a 110-degree cone of 14 metres plus a 1.5 metre circle around the player. A creature shows when it is inside, nothing blocks the line, and it is lit well enough: the range shrinks to 2.5 metres for things in the dark. A lit creature is therefore visible from far away at night. From a roof the player also sees the street.

**Memory.** Each tick, rays are cast against the same blockers as `SightQuery`. The shader `sight_memory.gdshader` compares every pixel with the nearest rays and draws what lies outside in dim grey.

**Ambient.** `AmbientLight` blends the colour keys of the current phase. The exposure is the brightness of that colour, so the picture and the rules cannot disagree. Below ground there is a fixed, almost black colour.

**Exposure** is the ambient light plus every light on the same height level that reaches the place, up to 1. `LightShape` makes both the texture of a light and its value at a point. Light does not cross height levels.

**Visibility** combines exposure, speed, weather and the modifiers.

## Tuning

`content/tuning/senses.json`:

| Table | Holds |
| --- | --- |
| `sight` | the cone, the ranges, soft edges, the effect of weather, and the number of rays |
| `memory` | how grey and dim memory is, and how fast creatures fade |
| `exposure` | how many sensors are measured per tick. The player's is measured every tick. |
| `visibility` | the score in darkness, standing still, at full speed, and in weather |
| `torch` | beam, brightness, and how much it lights its carrier |
| `lights` | how many lights may cast shadows at once |
| `ambient` | colour keys for each phase, from 0 (its start) to 1 (its end) |

## Performance

At most 12 lights cast shadows; the ones furthest from the middle of the screen lose theirs first. The golden case `twelve_lights` holds 14 lights, 40 walls and 150 creatures. It fails when a 960 x 540 frame takes over 150 ms with software rendering, which was about 45 to 55 ms when this was written. With 150 creatures the scripts cost about 2 ms. Real frame rates on a Steam Deck still have to be measured on one.

## Debug

| Command | Does |
| --- | --- |
| `senses [on\|off]` | Shows the numbers. Turns darkness and memory on or off. |
| `torch` | Switches the player's torch |
| `weather <fog> <rain>` | Sets both, from 0 to 1 |
| `overlay senses` | Shows the numbers live |

Sandboxes: `senses/street` and `senses/twelve_lights`.
