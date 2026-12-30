# Browser version

`make export-web` builds the game for browsers in `build/web/`. Serve that folder with any web server, for example `python3 -m http.server -d build/web`. Opening the file directly does not work.

| File | Does |
| --- | --- |
| `tools/web/shell.html` | the page: start button, loading bar, picture size and touch controls. Its texts are in `content/text/web.csv`, and `pack.py` writes them into the page in every language. The page follows the language of the browser |
| `tools/web/pack.py` | gzips the engine and the game pack and cuts them into parts, because hosts limit the size of a file |
| `tools/web/split.py` | moves the music into a pack of its own |
| `game/audio/audio_late_music.gd` | adds that pack to the running game |
| `game/flow/flow_browser.gd` | the defaults that differ, and telling the page when play starts and stops |

## How it differs from the desktop

- **Keys.** Crouch is C, dodge is Z and crafting is B (`UiBindings.WEB_KEYS`). Browsers keep Ctrl and Alt combinations: crouching forward with Ctrl+W would close the tab.
- **Touch.** On phones and tablets the page draws a gamepad over the picture and reports it as a real one, so prompts and menus need nothing extra. Dragging on the left moves, pushing further runs, dragging on the right aims, and a tap is a click. The page says how much of the picture its buttons cover (`escapeCovers`), and the display stays clear of that (`UiSafeArea`). In menus the buttons are gone and the game gets the touches itself: a tap counts as the gamepad and not as a mouse (`UiService.is_touch`), and every `UiPrompt` is a button. The page adds "Back" for a screen without a way back of its own (`FlowBrowserBack`).
- **Threads.** The build uses none, so it needs no special headers from the host. Loading a region stops the picture for a few seconds.
- **Sound.** The browser plays the sounds, so effects on audio buses, such as muffling and echo, are not heard. Volume and direction are.
- **Music** arrives after the game has started, all but the menu's. Until then play is without music.
- **Saves** stay in the browser, in IndexedDB. Clearing the site's data deletes them. The browser writes there some time later and not at all while the page closes, so the page also keeps the newest save in `localStorage`, at once (`FlowBrowserSaves`). At the start the newer of the two counts. The game saves when the page is hidden or closed.
- **When the browser refuses to store** the saves, a bar says so and offers the newest save as a file. The start page can load such a file into a free run. On claude.ai the page may not start a download itself: the artifact must declare the capability `downloads: true` beside `ui`, and the page then asks the host to save the file. Without it, the save is copied to the clipboard.
- **Quit to desktop** is not offered.
