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
| Screen shake, vibration, flashes, lockpicking without timing | the features themselves | |

## Rules for other features

- **Never write `Engine.time_scale`.** Set `AccessSpeed.moment` to a share and back to 1. Something that plays while the flow is paused, such as the flight, multiplies its time by `AccessSpeed.share()`.
- **Never read keys or buttons**, only actions. Then remapping and one-press controls work by themselves.
- **An action that takes time** uses `Interactable.hold_seconds`, so that one press can stand for holding it.

## How it works

- **Aim assistance** bends what `PlayerAim` returns, so blows, shots and the view follow it. It knows only enemies that the player sees, so it gives nothing away. Whoever uses no stick or mouse to aim faces the nearest enemy while fighting. In a sprint the player still faces the way they run.
- **Game speed** is the only writer of `Engine.time_scale`. Physics keeps its number of steps per second, so slow play is as smooth.
- **A heavy attack with two presses** lets go by itself when the blow falls or is knocked away.

## Tuning

`content/tuning/accessibility.json`, `aim_assist`: the angle and distance in which a target counts, how far the aim is pulled (1 is all the way), and how near an enemy has to be for players who do not aim.
