# Interface

Menus, settings, key remapping and the display during play. Look at it with `make run ARGS="--sandbox=ui"` for the display and pause menu, or `--sandbox=ui/gallery` for the main menu with made-up saves.

## Parts

| Class | Does |
| --- | --- |
| `UiLayer` | A canvas layer whose `root` follows the interface size setting. The world is not scaled. |
| `UiScreen` | Base of every menu screen: keeps the focus, goes back, opens a screen on top with `push` |
| `UiPageScreen` | A screen with a heading, a body and the button prompts |
| `UiKit` | Builds labels, buttons and lists with the right look, sound and focus |
| `UiTabs`, `UiChoice`, `UiRow`, `UiSettingRow`, `UiGlyph`, `UiPrompt` | Shared widgets |
| `UiService` | The device in use, and storing key bindings. `UiService.current()` |
| `UiBindings` | Changes the `InputMap` and reads and writes `user://controls.cfg` |
| `UiHudShell` | Holds the `hud` slot. Registered as `scenes/hud`. |
| `UiMainMenu` | Registered as `scenes/main_menu` |
| `UiPauseMenu` | A world system. Moves the flow between `PLAYING` and `PAUSED`. |

## For other features

- **A setting:** define it in `content/settings/<feature>.json` and it appears on the page of its category. A range is shown as a percentage. The options of a choice need the text keys `<name_key>.<option>`. `order` is its place on the page (lower comes first, 100 if left out), and the text `<name_key>.about` explains it below the list. With `per_screen` the options "1", "2" and so on are monitors, and only those that are plugged in are offered. With `per_language` the languages of the game are added to the options, and it is only offered in the main menu.
- **A screen:** extend `UiScreen`, fill `content` in `_build()`, set `screen_id`, and open it with `push`. Everything focusable works with a gamepad, a keyboard and a mouse. Check it with a scenario that sends real gamepad events, like `tests/scenario/ui/test_ui_menus.gd`.
- **An option of a new game:** use the `new_game_options` slot. It stands on the page after the choice of a slot. A method `start_question() -> UiConfirm` asks before the run starts, or returns null.
- **Every new screen** gets a case in `tests/scenario/ui/test_ui_gamepad.gd`, which checks that a gamepad alone reaches every button and gets back out. Screens fade in by themselves (`transition.seconds`).
- **A pause tab:** use the `pause_tabs` slot. Give the page something that can take the focus.
- **An entry of the pause menu:** use the `pause_menu` slot, like `main_menu` below.
- **An entry of the main menu:** use the `main_menu` slot with a `UiScreen` and `params.title_key`. With `is_available()` it can stay hidden until there is something to show.
- **A display widget:** use the `hud` slot, and name an `area` in the entry's `params`: `left` (clock, tasks, home), `centre` (a boss, a finale), `right` (notifications) or `bottom` (lines and hints). An area stacks its widgets by `order`, moves out of the way of the others and stays inside `UiSafeArea`, so a widget with an area must not set its own position. A widget without one places itself. If that is in a lower corner, add it to the group `UiHudShell.CORNER`, and the text at the bottom goes above it. That text also keeps clear of both lower corners that touch buttons cover (`UiSafeArea.clear_of_corners`).
- The display is hidden while the game is paused. `"in_menus": true` keeps a widget in view.
- **Pictures:** the picture runner turns the clock off. A case about the display asks for it with `"clock": true`. `"scale": 1.4` sets the interface size, on a screen laid out as a window is.
- **A long text beside a list:** add a `UiStickScroll` to its `ScrollContainer`, and the right stick scrolls it while the focus stays in the list.
- **A tooltip:** `UiTooltip.attach(control, lines)`, where `lines` returns a `PackedStringArray` when it is asked. It opens beside a control that keeps the focus for `tooltip.delay_seconds`, so it works with a gamepad too. Never use `tooltip_text`, which only a mouse can read. Beside a list whose details stand next to it, put the text into the details instead.
- **A button prompt:** `UiPrompt.create(&"interact", &"my.text")`, or `UiGlyph.create(&"interact")` for the symbol alone. Both follow the device and the player's bindings.
- **Notifications and subtitles:** emit `Events.ui.toast_requested` or `subtitle_requested`. The same notification again counts up.
- **Colours:** `get_theme_color(&"accent", &"Palette")`. The palette has `text`, `muted`, `accent`, `danger`, `infection`, `steel`, `panel`, `line` and `backdrop`. Bone white (`infection`) is for the infection and red (`danger`) for damage, so do not use them for anything else.
- **A new input action** that players may change goes into `UiBindings.SECTIONS`, with a name in `ui.action.<action>`.

## How it works

- **The status tag** shows itself when health, stamina or Viral Load changes, and stays while one is critical. A setting keeps it on or off.
- **Remapping** keeps one input per action and device. Taking an input that is in use swaps the two actions. Pause, the console and the sticks cannot change, and menus always use the same buttons. While waiting for an input, Esc, Start or any input of the other device cancels.
- **Resuming** waits until the button is released, so going back does not also dodge.
- **A gamepad that disconnects** during play opens the pause menu. So does leaving the window, unless `setting.gameplay.pause_unfocused` is off.
- **Leaving a run** saves it first. If that fails, the menu says so and asks again.
- **High contrast** (`UiContrast`) changes the colours and panels of the project theme, so whatever uses theme types follows it.
- **One press for sprint, crouch and block, and two for a heavy attack,** is `PlayerHeldButtons`: it keeps the action pressed, so the rest of the game sees a held button.
- **Game flow and saves** are reached through `UiRun`, by method name: the service `flow` and `saves_of` and `delete_run` on the save service. Until those exist, the entries that need them are disabled.
- **Long texts:** every screen has to hold a longer language, and [a test](loc.md) checks it. `UiKit.let_wrap(button)` lets a button take two lines, `UiColumnHeading` shrinks a heading to a narrow column.
- **Fonts** are Barlow and Barlow Condensed, stored as Godot resources. The project theme loads before the first import, when a `.ttf` cannot be read yet. To replace one, load the new file into a `FontFile` with `data` and save it as `.res`. Letters that they lack come from the fonts of a translation, see [localisation](loc.md).

## Tuning

`content/tuning/ui.json`: timing of the status tag, notifications and held directions, the critical levels, and subtitle sizes.

## Sounds

`sfx.ui.move`, `sfx.ui.accept` and `sfx.ui.back`, through `Services.audio.play_ui`.

## Debug

`toast <text key>`, `subtitle <speaker key> <text key>`, `viral <0-100>` and `glyphs <keyboard|gamepad>`.
