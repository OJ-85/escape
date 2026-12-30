# Benchmark

Measures how smoothly the game runs on a computer. It plays by itself for about seven minutes and never touches the player's runs.

```
Escape.exe -- --benchmark                 everything
Escape.exe -- --benchmark=stacks,crowd    one region, and the crowds
```

From the repository: `make run ARGS="--benchmark"`.

1. In every region it walks 15 seconds by day and 15 seconds in a wet night, at the speed of a sprint. Then 60 infected hunt the player there.
2. Then 0, 30, 60, 90 and 150 infected hunt the player.

At the end the folder with the report opens: `benchmark_<time>.txt` to read, `.json` to compare. Both name the processor, the graphics card and the window size. The game runs without a frame limit meanwhile. `graphics` is the time of the graphics card and is 0 where the driver does not tell. `MB` is 0 in release builds, which do not count their memory.

## Every night

`tools/benchmark/nightly.sh` runs it without a picture, counts what is drawn in every place, and compares both with `tools/benchmark/expected.json`. It fails when frames, memory, nodes or draw calls got clearly worse; the margins are at the top of `compare.py`. When a change is worth its cost, run `tools/benchmark/nightly.sh --update` alone on a machine and commit the file.
