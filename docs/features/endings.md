# Endings and epilogues

What the player reads when a run is over. How slides are chosen is in [escape.md](escape.md); this page lists what is written. Look at any of it with `make run ARGS="--sandbox=escape/slides"`, or `ending <id>` in the console during a run.

## The order of an escape

1. **The route**, `content/endings/<route>.json`. One slide is only for a carrier, because each route hides that in its own way.
2. **Who came out**, `epilogue_company`: nobody else, one, two to five, or six and more.
3. **The companions**, `companions`: saved, left behind or dead, see [companions.md](companions.md).
4. **The state and the blood**, `epilogue`: what became of Cauterize, then clean or carrier.
5. **The last page**, `epilogue_last`. There are 16, one for each combination of clean or carrier, alone or not, and Cauterize on time, late, stopped or never planned.

`tests/unit/endings` checks every combination: exactly one slide of each kind, a text that fits the screen, and no picture that does not exist.

## Endings without an escape

- **Stay:** the Viral Load is at 100 for 20 seconds and the Choir is allied. It tells of the planes too, but has no epilogue.
- **Ash:** Cauterize falls. The slides ask who stood beside the player, whether Wren is an ally, and whether the way out was already packed.

## Writing more

- Two or three sentences, in the present tense, about one thing that can be seen. No verdicts on what the player did.
- `carrier_alone` and the like go by what the player did, not by route. Whoever is `together` may be one person or nine.
- A file that is to follow the last page needs an `order` above 30.
