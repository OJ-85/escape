# Filming the game

`tools/release/demo/capture/film.sh` opens a run of the real game, puts everybody in their places, lets a bot play and films it.

```bash
tools/release/demo/capture/film.sh still plaza_fight    # build/capture/plaza_fight.png
tools/release/demo/capture/film.sh film plaza_fight     # build/capture/plaza_fight.mp4
tools/release/demo/capture/trailer.sh                   # films all shots, then cuts build/store/trailer.mp4
```

Without a graphics card a second of film takes about half a minute.

## A shot

`capture/shots/<shot>.json`. Places are cells of `place`, a location of Millrace, as in its `.map` file.

| Key | Meaning |
| --- | --- |
| `about` | what is seen |
| `seed`, `day`, `hour`, `weather` | the run; weather is `[fog, rain]` from 0 to 1 |
| `place`, `player`, `level` | where the player stands |
| `commands` | console lines to run first |
| `warm_up` | seconds of game before the shot, 12 if left out, so that messages are gone |
| `enemies` | `type`, `at`, and `hunts` if it already chases the player. With this key, nobody else is on the street. |
| `steps` | what the player does: the steps of a [bot scenario](../features/bot.md), with `at` for a cell |
| `camera` | points of a camera path: second `t`, cell `at`, `zoom`. Without it, the camera of the game. |
| `display` | false hides the display |
| `seconds`, `still` | length of the film, and the second of the screenshot |

The player cannot be hurt while filming. The fights are real apart from that.

## The trailer

`capture/trailer.json` lists the clips, their captions (`text`, and `text_height` in pixels from the top) and the music. `trailer.py` cuts them. Steam shows the first trailer without sound until somebody clicks, so the captions carry the story.
