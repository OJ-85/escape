class_name WeatherSky
extends RefCounted
## What the sky of a region wants at a time of the run: fog in x, rain in y and ash in z, each
## from 0 to 1. It follows from the seed and the time alone, so a loaded game has the same weather.
## The regions are in content/tuning/weather.json under `skies`.

const MINUTES_PER_HOUR: float = 60.0
const HOURS_PER_DAY: float = 24.0


## False for regions that decide their weather themselves, or that have none.
static func has(region: StringName) -> bool:
	return _tuning().table("skies").has(_name(region))


static func at(region: StringName, minutes: float) -> Vector3:
	var slot: float = minutes / (_tuning().number("slot_hours") * MINUTES_PER_HOUR)
	var first: int = floori(slot)
	var share: float = smoothstep(0.0, 1.0, slot - first)
	var sky: Vector3 = _slot(region, first).lerp(_slot(region, first + 1), share)
	# The clock counts from dawn, and fog is thickest there.
	var since: float = fposmod(minutes / MINUTES_PER_HOUR, HOURS_PER_DAY)
	var away: float = minf(since, HOURS_PER_DAY - since) / _tuning().number("dawn_reach_hours")
	sky.x += clampf(1.0 - away, 0.0, 1.0) * _number(region, "dawn_fog")
	return sky.clamp(Vector3.ZERO, Vector3.ONE) * _begun(region, minutes)


## 0 on the first days of a run where the region asks for that, then 1.
static func _begun(region: StringName, minutes: float) -> float:
	var start: float = _number(region, "from_day") * HOURS_PER_DAY * MINUTES_PER_HOUR
	return clampf((minutes - start) / MINUTES_PER_HOUR, 0.0, 1.0) if start > 0.0 else 1.0


static func _slot(region: StringName, index: int) -> Vector3:
	var random: RandomNumberGenerator = Rng.fixed(
		&"weather", StringName("%s/%d" % [_name(region), index])
	)
	# Every number is drawn each time, so that tuning one value does not reshuffle the others.
	var is_clear: bool = random.randf() < _number(region, "clear_share")
	var fog: float = random.randf() * _number(region, "fog_most")
	var is_raining: bool = random.randf() < _number(region, "rain_share")
	var rain: float = random.randf_range(0.25, 1.0) * _number(region, "rain_most")
	var is_ash: bool = random.randf() < _number(region, "ash_share")
	var ash: float = random.randf_range(0.3, 1.0) * _number(region, "ash_most")
	if is_clear:
		return Vector3.ZERO
	# Rain washes the ash out of the air.
	return Vector3(fog, rain if is_raining else 0.0, ash if is_ash and not is_raining else 0.0)


static func _number(region: StringName, key: String) -> float:
	return _tuning().number("skies.%s.%s" % [_name(region), key])


static func _name(region: StringName) -> String:
	return String(region).trim_prefix("region.")


static func _tuning() -> TuningTable:
	return Content.tuning(&"weather")
