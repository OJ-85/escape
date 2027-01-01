# The line worker's papers

![Map, log, board and lock before and after](../../tools/artpaint/fieldwork.jpg)

The [paintings](../../tools/artpaint/recipes/art_58.json) carry no lettering. Names, entries, requirements and notes are still game text. The map blends one folded sheet into the base and unexplored layer. The exploration mask, roads, mouse hit areas and zoom are unchanged. Only already printed landmarks gain symbols for medical buildings, stations and depots or other stops.

![A pencil circles a new safe place](../../tools/artpaint/pencil.jpg)

The pencil takes 260 ms to circle a mark. Reading, editing and erasing work from the first frame. Reduce menu motion skips the circle. The animation belongs to the view and a save still holds just the note.

## Log and board

![Factions, letters, evidence and a route at 140% scale](../../tools/artpaint/papers.jpg)

The notebook spine stays between the two scrolling columns. Carried evidence, the courier bag and transfer orders appear after the radio entries. Focusing one shows the inventory description without spending an item. Calloway's letters stay sealed. Letter jobs have their summaries on clippings. The log uses the four faction stamps from ART-55 beside the standings and bylines.

The board pins a photograph to each known route's card. The string connects the chosen card to its own plan. Moving between cards returns the text to the start. The right stick scrolls the longer sheets while focus stays on a card.

### Handheld check

Godot rendered the same six routes at 1280 × 800 with 140% UI scale. The earlier capture ran on 0c31a77, whose map, journal, board and lock code matches 6d82a2d. The plan text gained width from 210 to 554 logical pixels. The following heights come from the laid-out text column.

| Route | Earlier height | New height |
| --- | ---: | ---: |
| Sample culvert | 1008 | 467 |
| Paper | 978 | 481 |
| Under | 1614 | 755 |
| Signal | 1592 | 768 |
| River | 1192 | 611 |
| Air | 1739 | 809 |

All six still use the same number of focus moves. The four faction entries fit in the log together. These checks cover wrapping, navigation and scroll distance. Human reading times and a physical handheld remain untested.

## Pins

![Three timed positions and steady picking](../../tools/artpaint/pins.jpg)

The current pin rises near its target. A set pin stays up with a tick beneath it. The original timing track, pointer, input and success zones still decide the result. Steady picking shows only caught pins and its usual message. Reduce menu motion also suppresses the spring motion without turning off the timing guide.
