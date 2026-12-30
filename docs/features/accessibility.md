# Accessibility

Options for players who see, hear, move or react differently. They stand on the pages "Accessibility" and "Controls" of the settings. Everything is off or at its usual value at first.

| Option | Where | Note |
| --- | --- | --- |
| Aim assistance | `AccessAim` | Turns the aim towards an enemy that is nearly in it. Light and strong. |
| Game speed | `AccessSpeed` | 50 to 100 percent, only while playing |
| Block, sprint and crouch with one press, heavy attack with two | `PlayerHeldButtons` | |
| Long actions with one press | `AccessLongPress` | |
| Swapped sticks, keys for aiming | `UiBindings` | |
| Remapping, high contrast, text size, subtitles | [ui.md](ui.md) | |
| Sound captions | `AccessCaptions` | Words for sounds around the player, with an arrow to where they come from. |
| Flashes and flickering lights | `AccessFlash` | Below half, nothing blinks. |
| Infection on the screen | `ViralScreen` | Veins, pale colors, glare. The part that helps to see always stays. |
| Screen shake, vibration, lockpicking without timing | the features themselves | |

## Rules for other features

- **Never write `Engine.time_scale`.** Set `AccessSpeed.moment` to a share and back to 1. Something that plays while the flow is paused, such as the flight, multiplies its time by `AccessSpeed.share()`.
- **Never read keys or buttons**, only actions. Then remapping and one-press controls work by themselves.
- **An action that takes time** uses `Interactable.hold_seconds`, so that one press can stand for holding it.
- **A new sound** needs a text `caption.<sound ID without "sfx.">` in the feature's own text file, or an entry with a reason under `captions.none` in `content/tuning/accessibility.json`. `tools/validate/check_accessibility.py` fails without. Do not name what the game keeps secret: the Caller's borrowed voice is only "a voice".
- **A color never stands alone.** `AccessStripes.mark(bar, is_danger)` puts stripes on a bar that turns red, `AccessPowerSign` draws a line or a ring beside a lamp that says on or off, and marks on the ground change their shape as well. These signs are always there, without a setting.
- **Light that jumps** is multiplied by `AccessFlash.amount()`, and whatever blinks or flickers in a quick row stays steady while `AccessFlash.is_calm()`. `WorldLight.flicker` and `ArtEffects` already do this.

## How it works

- **Aim assistance** bends what `PlayerAim` returns, so blows, shots and the view follow it. It knows only enemies that the player sees, so it gives nothing away. Whoever uses no stick or mouse to aim faces the nearest enemy while fighting. In a sprint the player still faces the way they run.
- **Game speed** is the only writer of `Engine.time_scale`. Physics keeps its number of steps per second, so slow play is as smooth.
- **A heavy attack with two presses** lets go by itself when the blow falls or is knocked away.

- **Captions** listen to `AudioEvents`, so a feature that plays its sounds through `Services.audio` does nothing more. The same sound again renews its line. Warnings stay longer and are never pushed out by something harmless. Sounds of what the player does or can see are left out.

## Tested by the bot

`tools/accessibility/nightly.sh [picture|words|hands|slow]` plays Act 1 to its end with a group of the options on.

## Tuning

`content/tuning/accessibility.json`, `aim_assist`: the angle and distance in which a target counts, how far the aim is pulled (1 is all the way), and how near an enemy has to be for players who do not aim.

`captions`: how long a line stays, how many there are, which sounds are warnings (`alarms`), which are told only when unseen (`only_unseen`).
