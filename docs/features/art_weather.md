# Rain, ash and water

![Weather on the same road, from clear to fog, ash, rain and storm](../../tools/artrender/weather/visibility.jpg)

The same four Husks stand 6, 12, 18 and 24 metres from the player. The heavy storm slants the rain further and pushes sheets across the street. Rising and falling gusts bend the streaks. Fog has two drifting layers, with wisps crossing low banks. Turning flakes of soot leave fine stationary deposits in the ash drifts. The existing weather model still decides how much lies on the ground, how fast wet pavements dry, how a storm strikes and how far anyone sees.

## Reading the road

![Five instants at the shop wall](../../tools/artrender/weather/eaves.jpg)

Kepler Gas at 3× with only the wet ground layer and map tiles. Follow the bead from brick to asphalt. Room markers stop at the inside face of a wall. The weather cover records the top tiles separately so the drip lands on the exposed side. One cover pixel is one metre. Full red means shelter, partial red marks eaves, green suppresses puddles and blue gives water direction. The material breaks reflections into vertical streaks under actual lamps. The existing thunder and two lightning strokes keep their timing and the reduced flash setting.

## Water

![Millrace seed 43 across the bank, 0.75 seconds between pictures](../../tools/artrender/weather/current.jpg)

WeatherCover reads the nearest stretch of the generated waterway at the centre of a 16 metre chunk. It reduces its direction to a cardinal axis. A tight bend or junction can therefore change direction abruptly. Foam follows the neighbouring cells across chunk edges. Leaves bob in the current with a small wake. The river escape uses the boat's actual current, including waves in a storm and still water in the trial. Flotsam and boat physics stay with RiverRun. Below ground, DenWater uses the same surface pattern at low speed. A step that makes a splash sends a ring out from the player's feet. Pumping drains the whole effect.

The data texture is rendered numerically. Its first two channels reproduce the original ground wear and puddle positions byte for byte. The third uses warped cell boundaries for foam. Run `PYTHONPATH=tools/artgen .tools/artgen/bin/python tools/artrender/weather/field.py` from the root to rebuild it and its hash. Godot imports it with mipmaps.

## Checking visibility

Run `.tools/godot/godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 60 --resolution 960x216 res://tools/artrender/weather/review.tscn` with a display. The pairs in `build/weather_*.png` use the same poses, weather time and parking surface, once with the actors and once without. For each centre at x = 282, 474, 666 or 858 and y = 108, take the root mean square RGB difference in a 50 pixel square. This measures the contrast the actor adds over that background. Here is the ratio to the same experiment before ART-43, in percent.

| Sky | 6 m | 12 m | 18 m | 24 m |
| --- | ---: | ---: | ---: | ---: |
| Clear | 100.0 | 100.0 | 100.0 | 100.0 |
| Fog | 116.0 | 109.2 | 100.5 | 107.9 |
| Ash | 100.2 | 100.8 | 101.5 | 101.7 |
| Rain | 100.3 | 100.3 | 99.7 | 100.3 |
| Storm | 100.0 | 101.8 | 108.8 | 105.7 |

The first storm pass lost 6% at 6 metres. Separating the wind of the high cloud from the angle of the streaks and reducing their opacity brought it back. This controlled view tests the layers in isolation. Different backgrounds, lighting, moving targets and human recognition times were outside the measurement.
