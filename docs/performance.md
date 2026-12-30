# Performance and Steam Deck

The budgets are in [plan.md](plan.md), "Performance budgets". How to measure is in [benchmark.md](features/benchmark.md).

## Where it stands

Measured on 2026-12-30 on a cloud machine with four slow processor threads (2.1 GHz) and **no graphics card**. The game has never run on a real graphics card or a Steam Deck.

| Budget | Measured | State |
| --- | --- | --- |
| 60 frames per second at 1080p on a Steam Deck | processor 3 to 4 ms while walking, 7.5 ms with 60 hunters in a wet night, in every region | graphics part unknown |
| 150 infected with full behaviour | 13 to 15 ms in the middle, 21 ms for the slowest 1%, before drawing | holds only just, no room left for drawing on a machine this slow |
| 12 lights with shadows | limited by `LightingSystem` | met |
| A region loads in 10 seconds | 3.3 to 7 seconds, drawing without a graphics card | met here |
| 2 GB of memory | about 420 MB, and 165 to 220 MB for the graphics card | met |

Every night `tools/benchmark/nightly.sh` measures each region by day, in a wet night and with 60 hunters, and fails when one got clearly worse.

## Finding what is slow

- **Processor:** `godot --headless --path . --fixed-fps 60 -d --profiling -- --benchmark=crowd` prints about once a second what each function cost in one frame. `self` includes the engine functions it calls. The profiler itself adds about a third.
- **Pixels:** without a graphics card, hide one node after the other and compare the time of a frame. At noon in Millrace the lights, the ground, the sun's shadows, the grey memory and the last pass over the picture each cost between a tenth and a third.
- Work that asks every enemy something belongs in one place per frame. The hints once asked all of them 18 times over.

## Defaults for a machine

`FlowMachine` in `game/flow/flow_machine.gd`. They are defaults: what the player chose stays.

| Machine | Default |
| --- | --- |
| Steam Deck and other handhelds | interface at 130%, shadows on medium, gamepad prompts from the first screen |
| No graphics card (also in the browser) | 720 lines, shadows and weather on low, and a message that says why it is slow |

## Steam Deck checklist

What Valve asks for: [compatibility review](https://partner.steamgames.com/doc/steamhardware/compat).

| Point | State | Checked by |
| --- | --- | --- |
| Everything can be reached with the default gamepad layout | done | every action has a button or a tab, see [input.md](contracts/input.md); scenarios in `tests/scenario/ui` |
| Prompts show the buttons of the Deck, also on the first screen | done | `FlowMachine`, `tests/golden/handheld/` |
| No text needs a keyboard | done | notes on the map are marks, run codes have letters on the screen |
| Runs at 1280 x 800 | done | sixteen pictures in `tests/golden/handheld/` |
| No letter is lower than 9 pixels at 1280 x 800 | done | `tests/unit/flow/test_flow_machine.gd`, for capitals and figures. Valve does not say whether small letters such as "a" count; the smallest of those are lower. |
| No launcher and no warning about the system | done | there is neither |
| Playable frame rate with the default settings, at least 30 | **needs a Deck** | run the benchmark, below |
| Suspend and wake up during play | **needs a Deck** | sound, gamepad and time of day go on as before |
| Steam's own button and keyboard over the game | **needs a Deck** and the Steam build | |
| Vibration, trackpads and touch screen | **needs a Deck** | a trackpad or a finger moves the mouse, so the prompts may change to keys |
| Text is comfortable to read at arm's length | **needs a Deck** | |
| Battery and fan | **needs a Deck** | try a limit of 40 frames per second |

On a Deck, start the Linux build in desktop mode with `./escape.x86_64 -- --benchmark`. It takes about seven minutes and opens the folder with the report.
