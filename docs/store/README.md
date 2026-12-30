# Store kit and demo

Everything a Steam page needs, prepared as files. Nothing has been uploaded, and there is no Steamworks account yet. "Escape" is a working title: a shipping title needs a trademark check first, and "Escape" alone is hard to find in a search.

| Page | Holds |
| --- | --- |
| [store_page.md](store_page.md) | texts, tags and settings for the page of the full game and of the demo |
| [disclosure.md](disclosure.md) | drafts for the content survey: generated content and mature content |
| [press_kit.md](press_kit.md) | the fact sheet for press and creators |
| [steam_upload.md](steam_upload.md) | the way to Steam: what is missing, how to build and upload |
| [capture.md](capture.md) | how to film a shot or take a screenshot |

## The demo

```bash
tools/release/demo/build.sh              # build/demo/linux and build/demo/windows
tools/release/demo/bot.sh --unhurt=yes   # plays the packed demo from a new game to its end, seeds 1 2 3
```

The demo is the first act: Millrace, six days, the first boss and the bridge. The run ends at the bridge with the slides of `ending.act1`, a page about the full game, and the summary.

- **Later acts are taken out, not locked.** `stage.py` copies the project into `build/.demo`, and `content_cut.py` takes later definitions, places, texts, pictures and sounds out of the copy. They are recognised by name (`LATER`), and so are things that point to a place of a later region. What the first act itself refers to always stays. A new region or route needs its name in that list. `tools/validate/check_demo.py` checks the result of the cut in every pull request.
- **The code is the same**, so the scripts of later bosses are in the pack, without anything that uses them.
- **Saves** are in a folder of their own, `Escape Demo`, because the demo cannot open a save from another region. Carrying a demo save into the full game is not built.
- **The wishlist button** appears when `content/tuning/demo.json` has the address of the store page.
- **The nightly check** builds the demo and plays one seed.

## Pictures

```bash
SIZE=3840x2160 tools/release/demo/capture/film.sh still key_wide key_tall
tools/release/demo/capture/film.sh still
tools/release/demo/store_art.sh          # build/store, checked against Steam's sizes
```

| Asset | Pixels | File |
| --- | --- | --- |
| Header capsule | 920 x 430 | `header_capsule.png` |
| Small capsule | 462 x 174 | `small_capsule.png` |
| Main capsule | 1232 x 706 | `main_capsule.png` |
| Vertical capsule | 748 x 896 | `vertical_capsule.png` |
| Page background | 1438 x 810 | `page_background.png` |
| Library capsule | 600 x 900 | `library_capsule.png` |
| Library header | 920 x 430 | `library_header.png` |
| Library hero, no text | 3840 x 1240 | `library_hero.png` |
| Library logo, transparent | 1280 x 720 | `library_logo.png` |
| App icon | 184 x 184 | `app_icon.jpg` |
| Shortcut icon | 256 x 256 | `shortcut_icon.png` |
| Event cover | 800 x 450 | `event_cover.png` |
| Screenshots, at least five | 1920 x 1080 | `screenshots/` |
| Trailer | 1920 x 1080, 30 pictures a second | `trailer.mp4` |

`demo/` has the capsules and the logo with the word "Demo", which a demo with a page of its own must show. Sizes are from the [Steamworks asset pages](https://partner.steamgames.com/doc/store/assets), read on 2026-12-29. Steam changes them now and then, so compare with its templates before uploading.

**The pictures are made from the game's own art**, because all art stays generated (Olli, 2026-12-30). The icons are the icon of the game. Renew everything when the look of the game changes: film, then `store_art.sh`. A picture from elsewhere can replace a file in `build/store`, and `store_art.py check` tells whether it fits.
