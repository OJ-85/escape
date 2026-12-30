# Weather

Rain, fog, storms and ash, and the wear of the ground. The code is in `game/fx/weather/`. Try it with `make run ARGS="--sandbox=weather/street"`.

`LightingSystem` holds how much fog and rain there is and what that does to sight, light and hearing. `WeatherSystem` draws it, whoever set it, and decides it for the regions that have an entry in the tuning file. Coldwater Valley has none, because `ColdwaterWeather` decides there.

| You want | Use |
| --- | --- |
| Certain weather in a set piece | `WeatherSystem.current(tree).hold(fog, rain, ash)`, then `let_go()` |
| It at once, without a slow change | `settle()` after `hold` |
| How stormy it is, 0 to 1 | `storm()`. Only the heaviest rain is a storm. |
| A stroke of lightning now | `lightning.strike()` |
| Weather for a new region | an entry under `skies` |

## How it works

- **The sky** (`WeatherSky`) follows from the seed and the hour, so nothing is saved. A region has slots of some hours, and the weather glides from one to the next.
- **Two layers** cover the screen: the ground layer lies between the ground and what stands on it, the air layer is above the people. Both take light, so rain shows around a lamp and is lost in the dark. Both are measured in metres of the world and stay put when the camera moves.
- **Roofs** (`WeatherCover`) come from the `room` markers of a map, one pixel per metre. A house without a `room` marker is rained into.
- **The ground layer** also works in dry weather: broad patches of light and dark hide that ground textures repeat. In rain it lays puddles, which darken what is under them and throw lamps back in pieces. They keep off the tiles named in `puddles.none_on`, where water sinks in. While nothing is wet and no ash lies, `weather_ground_dry.gdshader` draws the same patches for about half the cost.
- **Lightning** is only a picture and a sound. It does not raise anyone's exposure. The setting "Lightning flashes" turns it down or off.
- It is a `play_systems` entry, so sandboxes do not show it. Golden pictures that open a whole play scene, such as `viral/kin_day`, show the ground layer.

## Tuning

`content/tuning/weather.json`: how fast weather changes, wets and dries the ground, storms, and for each region the share of clear slots, the most fog, rain and ash, fog at dawn, ash that always lies on the ground (`lying_ash`), and the day the weather begins (`from_day`; the first day in Millrace is clear for the tutorial).

## Debug

`sky [<fog> <rain> [ash]]` holds weather, or gives it back to the region. `lightning` strikes once.
