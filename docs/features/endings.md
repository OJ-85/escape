# Endings and epilogues

What the player reads when a run is over. How slides are chosen is in [escape.md](escape.md); this page lists what is written. Look at any of it with `make run ARGS="--sandbox=escape/slides"`, or `ending <id>` in the console during a run.

## The order of an escape

1. **The route**, `content/endings/<route>.json`. One slide is only for a carrier, because each route hides that in its own way.
2. **Who came out**, `epilogue_company`: nobody else, one, two to five, or six and more.
3. **The companions**, `companions`: saved, left behind or dead, see [companions.md](companions.md).
4. **Those who stayed**, `epilogue_people`: a page for each decision of the main story that mattered, see [main_story.md](main_story.md).
5. **The state and the blood**, `epilogue`: what became of Cauterize, then clean or carrier.
6. **The last page**, `epilogue_last`. There are 16, one for each combination of clean or carrier, alone or not, and Cauterize on time, late, stopped or never planned.

`tests/unit/endings` checks every combination: exactly one slide of each kind, a text that fits the screen, and no picture that does not exist.

## Endings without an escape

- **Stay:** the Viral Load is at 100 for 20 seconds and the Choir is allied. It tells of the planes too, but has no epilogue.
- **Ash:** Cauterize falls. The slides ask who stood beside the player, whether Wren is an ally, and whether the way out was already packed.

## After the summary

Escapes and Stay go on to the credits. Then come the unlocks, once for each: `EndingScreen` puts the screens in order. Try them with `--sandbox=escape/outro`.

- **The seat:** the player gives Strand the evidence for a flight out alone. It is remembered, and no escape.
- **`EndingRecord`**, a service, remembers over all runs how often and how early each ending was reached, and its slides. It lies in `user://endings.cfg`, beside the saves. An ending counts if it is an escape or has `"remembered": true`. Sandboxes do not write to it.
- **Ways out**, in the main menu once an ending was reached, lists them all and shows the slides again.
- **Mementos:** each escape lets the player take one item into a new game, chosen below the difficulty. Which one is in `content/tuning/endings.json`. A new escape route needs an entry there, or a unit test fails.

## Credits

`content/endings/_credits/credits.json`. **Names in square brackets are placeholders and have to be filled in before a release;** `check_endings.py` lists them. Every font or other licensed thing that ships needs an entry in `licences` with its text beside it. The licences of the engine come from the engine.

## Writing more

- Two or three sentences, in the present tense, about one thing that can be seen. No verdicts on what the player did.
- `carrier_alone` and the like go by what the player did, not by route. Whoever is `together` may be one person or nine.
- A file that is to follow the last page needs an `order` above 30.
