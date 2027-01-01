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
