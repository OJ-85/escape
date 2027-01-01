# Millrace street props

![Auto shop, school, river crossing and water tower in Godot](../../tools/artpaint/street_places.jpg)

A tyre lying on the shop floor leaves the floor visible through it. Low obstacles such as the sedan have a closed silhouette, heavy rim and short contact shadow. At the river crossing, the ambulance and striped barriers break up the road. The solid tank fills the roof inside its continuous ring of handrail. Use the map's physics category for cover. For example, the same tyre can be part of a low obstacle in the Stacks, and the same tank is low in other regions.

## Scale and condition

![Before above and after below, at 32 pixels per metre](../../tools/artpaint/street.jpg)

The [33 new paintings](../../tools/artpaint/recipes/art_33.json) join the rust sedan, dumpster, lamp post, mailbox, bin bag and wooden fence from ART-07. The earlier picture repeats the original car where no variant existed. From the top down, the new intact and burnt pairs are rust, cream, teal and olive. Each wreck has a broken roof with exposed seats, dark glass openings and surviving paint at the ends. For a new placement, append `_cream`, `_teal` or `_olive` to `sprite.world.car_sedan` or `sprite.world.car_burnt`. Rust takes no suffix. All eight use a 608 × 272 canvas with the same pivot.

The bus, carriage and water tank use [repeated panels](art_paint.md#large-roofs) at source resolution. The burnt steel and canvas bags have a weaker shine than glass and intact paint. The two floodlight lenses face right. These are static pictures. Moving parts and vehicle lights belong to ART-40.

![The same set at dusk, with point lights and as a grey proof](../../tools/artpaint/street_light.jpg)

The player on either side of the car rows gives the scale. The smallest props, including the hydrant and cone, each occupy a 16 × 16 pixel canvas at this zoom. The metal fence is a thin line here. Post caps break it up, while the little pale square ends distinguish a picket fence. The last row shows the same track section again beside the loose tyre. The grey proof is a desaturated Godot capture.

## Millrace placements

![Same station, school and plaza cameras before and after placement](../../tools/artpaint/placement.jpg)

The school has the teal pair and the cream wreck. The plaza has the olive pair. Both maps reuse the original positions and angles. The three cameras use the street level at (58.5, 7.5), (18.5, 55.5) and (46.5, 28.5) metres respectively, at zoom 1.

The track just east of the carriage used to belong to the next chunk. When that chunk loaded last, its leftmost rail covered the right end of the carriage. At column 63, row 6, the map now draws the rail in the same chunk as the carriage, one row earlier. The local ID `sprite.millrace.rail_end` uses the full ART-33 painting with 128 extra transparent pixels at the left. The pivot at (0, 128) sits three metres to the left of the visible centre. Its centre is still at column 66. Both original cells keep the same ballast and physics. The rail now streams with the carriage.
