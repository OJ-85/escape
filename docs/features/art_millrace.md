# Finding a place in Millrace

![Six views at midday, ART-31 on the left and ART-32 on the right](../../tools/artpaint/millrace.jpg)

The school has chalk squares on the path from the road. Look for the clinic's green cross between the counters and the doors. A train picked out in cream interrupts the station's yellow strip. The church has a worn rose in the aisle, the plaza a sunburst in the paving and the river crossing a row of chevrons by the wreck.

## Taking the same pictures

Use the Millrace golden scene at street level with a 736 × 416 viewport, zoom 1, hour 12 and seed 1. Centre the camera on the middle of the indicated square. The same setup works at 17 and 23 for dusk and night.

| Map | Column | Row | Decoration |
| --- | ---: | ---: | --- |
| school | 27 | 41 | hopscotch |
| clinic | 13 | 19 | triage |
| station | 42 | 20 | platform |
| church | 13 | 16 | rose |
| strip_mall | 40 | 22 | sunburst |
| river_bridge | 20 | 23 | toll |

Each map adds one decorative prop. Comparing the compiled scenes against 8483ea3, removing that one position, asset and angle from the three prop arrays gives the original scenes byte for byte. Ground, collisions, routes and spawn points stay the same.

## Light and materials

![Noon, dusk, a lamp at night and a greyscale proof](../../tools/artpaint/millrace_light.jpg)

The top row starts with a headstone, pew and fuel pump. Brick ends the middle row. Below are the roof, river, hedge, the earlier grass and a second stretch of water. A mailbox, bag and pipe give a size and colour reference. The grey panel is a desaturated Godot capture. The lamp can wash out the centre of the plaza tile, leaving the points of the star clear.

The [fifteen recipes](../../tools/artpaint/recipes/art_32.json) include separate floor, wall and roof paintings for Millrace. Asphalt, grass and concrete come from ART-07. Brennock still uses the Millrace water painting through its own ID.
