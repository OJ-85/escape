# Feel

What a hit, a shot or a fall feels like, across all features.

| Part | Where | Asked for with |
| --- | --- | --- |
| Hit-stop | `CombatHitStop` | `Events.fx.hit_stop_requested` |
| Shake and kick of the view | `PlayerCamera` | `Events.fx.shake_requested`, `Events.fx.kick_requested` |
| Vibration of the gamepad | `FeelRumble`, a world system | nothing of its own, see below |

- **A kick** pushes the view once in a direction and lets it swing back: along a blow, and against a shot. The setting for screen shake scales it as well.
- **A blow that kills** stops time longer and shakes harder, by `hit_stop.fatal_scale` in `content/tuning/combat.json`.
- **Vibration:** whatever shakes the view is felt too, so new weapons need nothing extra. Getting hurt, dying and the traversal moves in `content/tuning/feel.json` have their own. It works only while the gamepad is in use. A weak one never cuts a stronger one short. `setting.accessibility.rumble` scales or silences it.
- `FeelRumble.start` can be replaced in tests, which have no gamepad.
