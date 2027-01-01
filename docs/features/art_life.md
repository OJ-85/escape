# Movement in the streets

![Trees, brush, logs and rocks at normal zoom before and after the paintings](../../tools/artpaint/trees.jpg)

The [seven new paintings](../../tools/artpaint/recipes/art_40.json) join the pine from the proof. A bush, an oak, a dead tree, a hedge, the fallen log and two different stones keep their map footprints. A pile of rubble, fallen leaves and the player give the scale.

![Dusk, lamp and memory](../../tools/artpaint/trees_light.jpg)

## Wind and contact

![Three seconds in a storm, one frame every half second](../../tools/artpaint/gust.jpg)

Read across each pair. The wind runs down and to the left along the rain streaks. Gusts travel at the same five metres per second as sheets of rain. A high crown leans farther than the branches around its skirt. On the bare tree the tips flex while the cut trunk stays anchored. Look below the trees for sheets of paper turning and leaves shifting. The gusts lift and turn them around their starting points so nothing drifts through a wall.

A visible character pushes the nearest stems outwards. When the character leaves, they take about a third of a second to straighten up. A hedge follows the closest person along its length. If several people cross a hedge together only one parts it at a time. A character on another level or hidden by the sight system has no effect. Map collision, stealth and exposure stay the same.

## Streaming

[StreetLife](../../game/fx/life/street_life.gd) runs in play after the camera and weather. It visits the initial map chunks and listens for later loads and unloads. The same seed, world position and prop ID choose the same one of the four versions of paper, rubble, leaves in two sizes, puddles and oil from [ART-39](art_traces.md). This never advances a saved random stream.

The view skips hidden chunks and positions outside the camera or the player's field of sight. A plant stops where it was when last seen. Crowns share a subdivided mesh by size and acquire their material on first sight. The lighting maps move with the branches. The loading screen draws the new shader once to prepare both lit and unlit versions. Wind and contact distances are in [life.json](../../content/tuning/life.json).

Two isolated runs at the Millrace start tracked 15 planted chunks and five infected. In each, 600 calls to the animation update at 1/60 s took a median of 0.023 ms and at most 0.146 ms. With sight clipping removed and a storm over 1280 × 720, the median was 0.056 ms. In that artificial case the slowest calls reached 0.605 and 0.503 ms. These are CPU measurements of the vegetation and litter update only. They exclude loading chunks and drawing the frame.

## Still streets

![Six frames in Godot, about a quarter second apart, with the sun turned off for the last two](../../tools/artpaint/living.jpg)

The strip brings the props together to make the movements easy to compare. Find the laundry and red survey flag on the fences. Their hems lag behind the pinned edge. The temporary traffic signal on the striped barrier shows flashing amber. Below are a television scan, a vending machine indicator and a fan behind its grille. The sedan has a pair of hazard lights at each end. The reduced flash setting softens the pulses and holds the lights steady below the calm threshold. These marks add no light to the exposure calculation. Appliances have no power connection on the map, so their small standby indicators and fans are decorative.

The light on the right is a map lamp. Its existing flicker setting, switch and power supply still control it. The insects circling its bulb disappear when it goes dark. Dust drifts through the torch beam, with a few fainter grains close to the observer even with the torch off. Turning the torch sweeps through the dust.

At 3.2 metres the crow on the burnt car takes off and the rat by the bag runs away. Their wings and tails bend as they move. They are drawn on the canvas and have no navigation, collision, noise or save state. They can come back when a chunk is rebuilt. Short escape paths can cross obstacles. The player's sight rays and the camera cut off the movement.

## Combined cost

The full update includes the detail sprites and air. I tested it at the Millrace start using Godot 4.8 and software OpenGL at 1280 × 720. At the actual indoor starting position the sight rays exclude every crown. In a tight loop over 600 calls the update took 0.044 ms at the median and 0.162 ms at worst. Measuring between rendered frames instead gave a median of 0.374 ms. Over 200 frames each with and without motion the medians were 84.09 and 85.23 ms.

I then tested a storm with the camera fixed. To look through walls for this test I extended the sight rays to their full range and picked the busiest of 24 directions. This included five crowns. I alternated the effects on and off in 32 blocks of 20 frames. With the effects off, the original sprites replaced the crown meshes and the overlays were hidden. Omitting two settling frames from each block left 288 rendered frames in each group.

| Measurement | Moving | Still |
| --- | ---: | ---: |
| Animation update, median over 320 calls | 0.333 ms | 0 |
| Update, 95th / 99th percentile | 0.454 / 0.558 ms | 0 |
| Godot viewport render CPU, median | 83.663 ms | 83.563 ms |
| Godot viewport render GPU, median | 83.170 ms | 83.248 ms |
| Start of processing to end of draw, median | 86.658 ms | 85.555 ms |

The median update and the change in median renderer CPU time together come to 0.433 ms. The half millisecond target is not a bound on every frame. Whole-frame timings varied by more than the target. An earlier eight-block trial saw a 3.59 ms increase. Removing sight limits entirely exposed 21 crowns. Reducing the subdivisions of the shared meshes cut that median frame difference from 4.83 to 2.48 ms. These measurements do not establish the cost on a hardware GPU.
