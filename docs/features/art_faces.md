# Millrace in conversation

![First contact before and after](../../tools/artpaint/wren.jpg)

The person talking appears beside their name. Replies bring the player's lamp and shadow into view. Narration clears the speaker. Wren's Act 1 ID always gets the receiver, even in an interactive conversation. The separate Buffer encounter can take a portrait when that cast is painted. Until then an unknown speaker gets the chained door.

## Cast

![Millrace portraits in the dialogue renderer](../../tools/artpaint/cast.jpg)

The six people with at least ten spoken lines in person get three versions each. Read across for Calloway and Dunn, Haddad and Marsh, Teo and Pruitt. The last row shows Garrick, Rosalie, Lorne, the player, the radio and the door. Calloway keeps her calm portrait from the proof. Each of the other [paintings](../../tools/artpaint/recipes/art_57.json) has its own cut. The calm version served as a reference for the two expressions. They are separate paintings, so a change of expression can shift folds or strands of hair a little.

Line keys select the moments of fear and anger, so a translation or a different order of questions keeps the same performance. The unit test walks the dialogue data to catch an unused expression. It also checks both eyelids against each painting's visible bounds.

![Breath, light and blink](../../tools/artpaint/blink.jpg)

The body lifts against a stationary shadow and a warm light moves over it. The eyelids close for 140 milliseconds. Reduce menu motion returns the face to rest even during a blink.

## Small screens

![Calloway and Wren on widescreen and at handheld size](../../tools/artpaint/lines.jpg)

Both rows use 40-point subtitles. The first is 1920 × 1080. The second is 1280 × 800 at 140% UI scale in Godot. The portraits give up space before the words do. The panel resizes after wrapping settles, including on first opening. The scenario checks focus and fit with all six possible answers, then clears both portraits for narration.
