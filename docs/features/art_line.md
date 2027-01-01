# The Line at night

![Earlier and new menu, loading and death screens](../../tools/artpaint/line.jpg)

The title still comes from `ui.title`. A blank painted sign sizes itself around the label. The actual main menu and death screen are registered replacements for the flow defaults, so they use the same backdrop helpers. The helmet disappears with the button layer on waking.

![The lights turning in each act](../../tools/artpaint/line_motion.jpg)

Read across each pair five seconds apart. The menu remembers the furthest act reached on this machine. The first sky is steel blue. The industrial belt lights up the clouds in act two. The lamps in the Buffer turn the mist pale in act three. These changes reveal no landmarks. The separate wire painting sits in an unused corner of the wall texture so the fog can pass between the two without a separate animation sheet. Rain, mist and both lights use the same clock. Reduce menu motion stops it and makes dimming immediate.

## Arrivals

![Five regional loading pictures](../../tools/artpaint/regions.jpg)

The loading layer starts with Millrace. It checks the region after the old scene closes and the chosen save has loaded. Standing in a place counts as having reached it. A crossing save can name a destination before the player gets there, so on a first crossing the old picture remains until the region reports arrival. A local list in `user://line_<account>.cfg` keeps visits between runs, including after a one-life death. With no store the list is shared locally. It starts with the first arrival after this update and does not scan historical save files. It has no effect on travel or saved games.

The regional paintings use three separate vertical panels per place. The loading bar and advice keep their original positions. Only Millrace's picture survives the demo cut. The [recipes](../../tools/artpaint/recipes/art_56.json) give the prompt order, layers, positions on the transparent source canvas, cut instructions and final hashes. The sheet uses the original painting sizes or smaller, then the importer halves both dimensions.

## Playback check

The same 1280 × 720 offscreen viewport drew the earlier backdrop and the new one under Mesa llvmpipe. Each pass had 12 warm-up frames and 48 measured frames. These are frame intervals with no game world running, in milliseconds.

| In order | Median | 95th percentile |
| --- | ---: | ---: |
| Earlier | 6.87 | 13.79 |
| Painted | 7.79 | 17.87 |
| Painted | 6.50 | 13.65 |
| Earlier | 6.45 | 12.70 |

Reading both textures everywhere originally took 10.46 and 10.68 ms at the median. Restricting the two reads to the occupied bands brought this down. Frames 2 and 65 with reduced motion had identical hashes. This is a software rendering check, with no measurements on a physical handheld or in a browser.
