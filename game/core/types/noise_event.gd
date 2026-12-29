class_name NoiseEvent
extends RefCounted
## One sound that characters can hear. Emitted on Events.senses.noise_emitted.

## Share of the radius that remains for each height level the sound has to cross.
const LEVEL_FALLOFF: float = 0.5

var id: StringName = &""
var position: Vector2 = Vector2.ZERO
var level: Layers.Level = Layers.Level.STREET
var radius_m: float = 0.0
## The entity that made the noise. May be null or already freed.
var source: Node = null
var team: StringName = &""


## Loudness at a listener, from 1 at the source to 0 at or beyond the radius. Walls are ignored.
func loudness_at(listener: Vector2, listener_level: Layers.Level) -> float:
	var reach: float = Units.m(radius_m) * pow(LEVEL_FALLOFF, absi(level - listener_level))
	if reach <= 0.0:
		return 0.0
	return clampf(1.0 - position.distance_to(listener) / reach, 0.0, 1.0)
