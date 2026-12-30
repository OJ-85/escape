# Escape: guide for translators

Escape is a survival horror game. The player is trapped in Calder, a closed-off American state full of infected people, and looks for a way out. The tone is dry, tired and human. Nobody makes speeches. Fear comes from what is left unsaid.

## The table

Fill in the column `translation` of `escape_<language>.csv` and change nothing else. Save it as CSV in UTF-8. An empty cell stays English in the game.

| Column | Meaning |
| --- | --- |
| `what` | where the text is shown. "answer that the player picks" is what the player says or does |
| `speaker` | who says it. `glossary.csv` tells who that is and how they talk |
| `state` | `new`, `changed` (the English text is newer than your translation) or `done` |

Rows are in the order of the game where there is one, and a conversation stays together.

## What the game fills in

- `{item}` and everything else in braces is replaced in the game. Keep it as it is, and put it where your sentence needs it.
- For a word that depends on a number write `{days|day|days}`: the name of the number, then one form for each case. English has two forms, Russian and Polish three, Chinese and Japanese need none. The order is the one that gettext uses.
- For `{feet}`, `{yards}` or `{miles}` you may write `{metres}`, `{metres}` or `{km}` instead, with your unit. The game knows both.
- Keep `[b]` and other words in square brackets.

## What to look out for

- **The player has no gender, name or age.** Find a wording that fits everyone. The same goes for Wren, Kit, Reyes and Fenwick, see the glossary.
- **Two lines at most.** Speech has room for two lines on the screen, an answer for one. Buttons and headings should be as short as the English if you can. Screens have room for about a third more.
- **Everyone talks differently.** Strand, Solvay, Mother Aurel, Amsel and the bulletins of the Authority are formal, the others talk as people do. Where your language has a polite and a familiar form, strangers and officials are polite, and friends and companions are not.
- **Names of people stay.** The glossary says which other names stay.
- The game is for adults. Swearing is mild and rare, so do not add any.
- Sounds for deaf players (`caption.`) are short descriptions, not onomatopoeia: "Glass breaks", not "Clink!".

Ask when a line can be read in two ways. A question is cheaper than a wrong guess.
