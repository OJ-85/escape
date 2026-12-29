# Browser version

`make export-web` builds the game for browsers in `build/web/`. Serve that folder with any web server, for example `python3 -m http.server -d build/web`. Opening the file directly does not work.

| File | Does |
| --- | --- |
| `tools/web/shell.html` | the page: start button, loading bar, picture size and touch controls |
| `tools/web/pack.py` | gzips the engine and the game pack and cuts them into parts, because hosts limit the size of a file |
| `tools/web/split.py` | moves the music into a pack of its own |
| `game/audio/audio_late_music.gd` | adds that pack to the running game |
| `game/flow/flow_browser.gd` | the defaults that differ, and telling the page when play starts and stops |

## How it differs from the desktop

- **Keys.** Crouch is C, dodge is Z and crafting is B (`UiBindings.WEB_KEYS`). Browsers keep Ctrl and Alt combinations: crouching forward with Ctrl+W would close the tab.
- **Touch.** On phones and tablets the page draws a gamepad over the picture and reports it as a real one, so prompts and menus need nothing extra. Dragging on the left moves, pushing further runs, dragging on the right aims, and a tap is a click. In menus the game gets the touches itself.
- **Threads.** The build uses none, so it needs no special headers from the host. Loading a region stops the picture for a few seconds.
- **Sound.** The browser plays the sounds, so effects on audio buses, such as muffling and echo, are not heard. Volume and direction are.
- **Music** arrives after the game has started, all but the menu's. Until then play is without music.
- **Saves** stay in the browser, in IndexedDB. Clearing the site's data deletes them.
- **Quit to desktop** is not offered.
