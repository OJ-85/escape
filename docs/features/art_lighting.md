# Light and colour

![Millrace firehouse at one in the morning, before and after](../../tools/artrender/lighting/firehouse.jpg)

Parked ambulances come on partway through the street lighting sequence. A pair of short headlight beams stop at nearby solids. Each tests three directions every fifth of a second, so the shorter beam can disappear at a corner. The roof lights trade places slowly and hold steady with reduced flashes. These are cosmetic. They make no sound and leave detection alone.

## Fixtures

![Window, slats, cage and bare light above a torch and a parked ambulance at opposite phases](../../tools/artrender/lighting/fixtures.jpg)

MapLight looks for a window within reach of an indoor lamp. Its save ID selects the pattern, so a return visit restores the same room. Outside, underground and in rooms without a window the lamp has a wire guard. The original staggered switch times and the brief stutter remain. A moving torch cuts 33 rays through dust, fog and rain, following the solids on the carrier's floor. The sensor still uses the original smooth cone and falloff. The masks change only the picture.

GroundShade follows a prop's cutout, including the moving panels of interactive objects. It follows replacement parts as they enter the tree. Stains, flat litter and rugs have no raised edge. Creatures use the new soft shadow with their existing rigs. Flashes with shadows now compete with lamps in the same nearest-first selection. Low, medium and high allow 2, 6 and 12 respectively.

Run `PYTHONPATH=tools/artgen .tools/artgen/bin/python tools/artrender/lighting/masks.py` from the root to rebuild all six masks, the manifest and hashes. For the two pictures above, run `.tools/godot/godot --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 60 --resolution 1152x544 res://tools/artrender/lighting/review.tscn` with a display. The pictures land in `build/lamps44_19.png` and `build/lamps44_60.png`.

## Brightness

The region tones in `content/tuning/art.json` mix with highlights that move continuously from cool at dawn to warm in the afternoon. The [hourly measurements](../../tools/artrender/lighting/hours.csv) compare with 119ba19. Each entry averages the same five ART-01 landmarks in a region at 1280 × 720 under software OpenGL. Use the street camera and day one of the capture script, stepping through hours 0 to 23 and then 21.8. Lend the torch only at hour 1. Disable flicker and remove wandering infected as in ART-01. Take the third drawn frame after settling and average (299R + 587G + 114B) / 1000 over every pixel.

Across the 625 pairs, the largest changes in a single view were −1.94% at Tanner Field and +1.50% at the firehouse. No regional average moved more than 0.89% at any sampled hour. Across all regions the hourly changes ranged from −0.21% to +0.19%. The most shadow lights counted in a street view was ten. A separate unit test puts 14 lamps and 15 flashes in the same scene to exercise all three limits. These are measurements of the rendered frame and the lights registered for exposure. They do not measure human recognition time.
