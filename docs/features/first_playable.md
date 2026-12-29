# First playable map

Gate A12: one block of Millrace where every system from wave A works together, with a goal to reach. New game opened it until [Millrace](millrace.md) replaced it. Its test still plays it.

The player wakes in a locked block at 21:30. The radio names the way out: a gate in the east. Its key is in the back office of the market, and the key to the market hangs in the garage across the road. Walking out of the gate ends the run.

- **Map:** `content/locations/millrace/first_playable.map`, with loot, text and tuning files of the same name.
- **Bed:** hold `interact` to sleep until morning or until dusk, which also saves. See [hideout.md](hideout.md).
- **Test:** `tests/scenario/first_playable/` plays it from a new game to the ending with the test bot, including saving and continuing.
- **To replace what New game opens,** register another scene as `play` in the `scenes` slot with a higher order than the others. `FirstPlayable` shows how to extend `PlayScene` with a map.
