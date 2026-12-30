# Opening

Five lines between the last menu and the first morning. They say who the player is: a line worker of Crew Two at the Millrace depot, and the only one left of it. The three on the duty board, Boone, Ortega and Pickett, are the three names of `ending.epilogue.alone`. The calendar and the names are in [story_bible.md](story_bible.md).

`OpeningScreen` is the entry `opening` of the slot `scenes`. `UiRunSetupScreen` shows it after "Start" and opens the run at its signal `finished`, so tests and the console, which start runs through the flow, never see it. Accept shows the next line at once, and back skips the rest.

The texts are `opening.line_1` and so on in `content/text/opening.csv`. Their number and the fade are in `content/tuning/opening.json`.
