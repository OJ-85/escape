# Story pictures

What stands behind the slides of the endings, from `tools/artgen/artgen/generators/story.py`. A slide names one with `"image": "sprite.story.<name>"` (see [escape.md](escape.md)); without one, the drawn view of its mood shows.

They are 960 by 540 pixels, dark shapes against the light, and quiet in the lower third, where the text stands. Nobody has a face, so that every player can be the one who is meant. Their `.import` files ask for lossy compression, which makes all of them together less than half a megabyte in a build.

| Picture | Shows | Used by |
| --- | --- | --- |
| `bridge_dawn`, `skyline_dark` | the bridge out of Millrace, Brennock at night | the end of Act 1 |
| `line_gate` | a gate in the Line, open | `main_pause`; meant for the Paper route |
| `mast_night`, `buses` | the broadcast, the gap in the Line | the Signal route, Cauterize stopped |
| `mine_mouth` | the end of the No. 6 gallery | meant for the Under route |
| `river_boat` | a boat between searchlights | meant for the River route |
| `helicopter` | a medevac helicopter over the forest at dawn | meant for the Air route |
| `stay` | a lit roof garden in a dark town | meant for the Stay ending |
| `planes_high`, `town_burning`, `ash_field` | Cauterize | the Ash ending |
| `phone_box`, `companions` | alone, or not | the epilogue |
| `motel`, `ash_field`, `buses` | Cauterize on time, late, stopped | the epilogue |
| `ward`, `curtains` | clean, or a carrier | the epilogue |
