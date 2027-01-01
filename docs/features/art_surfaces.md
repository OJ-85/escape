# Shared surfaces

A tile spans four metres. The [recipes](../../tools/artpaint/recipes/art_30.json) use a square of 1024 pixels from each painting for the first 512-pixel tile. A second square farther across the painting gives the centre of the `_b` tile. Parking also has a `_c` cut between the two. A band cut from the first square wraps around all versions. Normal and shine maps come from the fitted painting. No new tile name needs to be placed by a map author.

## Parking lot

The old lot repeats the same long crack across the screen. I discarded a first painting with a similar problem. The finer aggregate leaves the pipe and the outline of the car clear. The view covers 30 by 17 metres in Godot at normal zoom. The upper row shows the old picture and a trial layout of the new variants. Below, the beam moves from left to right. ART-31 owns selection in live maps.

![Parking by day and under a lamp](../../tools/artpaint/parking.jpg)

## Material checks

The comparison shows the old surfaces on the left and the replacements on the right. Every square shows four tiles, a player, a Husk, a pipe and a rubbish bag. Read left to right in each row.

| Row | First | Second | Third | Fourth | Fifth |
| --- | --- | --- | --- | --- | --- |
| 1 | Asphalt | Ballast | Concrete | Dirt | Edge |
| 2 | Floor | Carpet | Green carpet | Clinic | Grate |
| 3 | Gym | Linoleum | School | Boards | Forest |
| 4 | Grass | Gravel | Growth | Mud | Obstacle |
| 5 | Parking | Roof | Metal | Shingle | Tar |
| 6 | Tunnel | Concrete wall | Block | Brick | Metal |
| 7 | Plaster | Timber | Worldgen floor | Worldgen roof | Worldgen wall |

![Before and after under the same sun](../../tools/artpaint/ground.jpg)

![Dusk, lamp and a greyscale check](../../tools/artpaint/lighting.jpg)

The last panel is a grey conversion of a dim neutral view. The lamp deliberately leaves one body near the edge of its reach. Dark objects are hardest to see outside the beam. I raised the brightness of ballast, grating, forest, grass, growth, mud and tunnel after the first pass. Walls keep their darker values and the wear on their cap stones, boards or metal ribs.

For each material, compare the top row of each variant with the top row of the first cut, and repeat for the other three edges. Across the 213 source maps the largest difference was zero. Opposite edges of one tile are adjacent samples of a continuous painting. Compression can change these values in game.

## Export

The ART-30 web build starts with 75.79 MB, an increase of 18.14 MB since the pre-proof build. The startup ceiling is 30 MB above that build. Loading the reassembled pack in headless Godot from an empty directory found all 71 surfaces with colour, normals and shine plus all 135 half-resolution character atlases. These checks cover the contents and size of the download. Browser performance on a player’s device remains to be measured.
