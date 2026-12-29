class_name NightPlan
extends RefCounted
## Everything one night will bring, decided at nightfall: waves of infected and events.
## Times are minutes since nightfall. Holds only plain data, so it can be saved.

## A plan without a night of its own still has some, so that it can be saved.
var conditions: NightConditions = NightConditions.new()
var budget: float = 0.0
## Each is {"minute": float, "units": {spawn ID: count}, "done": bool}.
var waves: Array[Dictionary] = []
## Each is {"minute": float, "id": event ID, "done": bool}.
var events: Array[Dictionary] = []


## The same conditions and generator always give the same plan. Events in `recent` are left
## out, so that two nights in a row differ.
static func make(
	from: NightConditions, random: RandomNumberGenerator, recent: Array[StringName] = []
) -> NightPlan:
	var plan: NightPlan = NightPlan.new()
	plan.conditions = from
	plan.budget = from.budget()
	var on_events: float = plan._choose_events(random, recent)
	plan._choose_waves(random, plan.budget - on_events)
	return plan


static func from_dict(data: Dictionary) -> NightPlan:
	var plan: NightPlan = NightPlan.new()
	plan.conditions = NightConditions.from_dict(data["conditions"] as Dictionary)
	plan.budget = data["budget"] as float
	plan.waves.assign(data["waves"] as Array)
	plan.events.assign(data["events"] as Array)
	# JSON turns whole numbers into floats.
	for wave: Dictionary in plan.waves:
		var counts: Dictionary = wave["units"]
		for id: String in counts:
			counts[id] = roundi(counts[id] as float)
	return plan


func to_dict() -> Dictionary:
	return {
		"conditions": conditions.to_dict(),
		"budget": budget,
		"waves": waves.duplicate(true),
		"events": events.duplicate(true),
	}


static func units_in(wave: Dictionary) -> int:
	var count: int = 0
	for amount: Variant in (wave["units"] as Dictionary).values():
		count += amount as int
	return count


static func cost_of(wave: Dictionary) -> float:
	var points: float = 0.0
	var counts: Dictionary = wave["units"]
	for id: String in counts:
		var def: NightSpawnDef = _spawn(id)
		points += def.cost * (counts[id] as float) if def != null else 0.0
	return points


func units() -> int:
	var count: int = 0
	for wave: Dictionary in waves:
		count += units_in(wave)
	return count


func spent() -> float:
	var points: float = 0.0
	for wave: Dictionary in waves:
		points += cost_of(wave)
	for event: Dictionary in events:
		var def: NightEventDef = _event(event["id"] as String)
		points += def.cost if def != null else 0.0
	return points


static func _spawn(id: String) -> NightSpawnDef:
	return Content.registry(&"night_spawns").get_def(StringName(id)) as NightSpawnDef


static func _event(id: String) -> NightEventDef:
	return Content.registry(&"night_events").get_def(StringName(id)) as NightEventDef


## Everything of a kind that can appear under these conditions, in a fixed order.
func _open(kind: StringName) -> Array[NightContentDef]:
	var result: Array[NightContentDef] = []
	for def: ContentDef in Content.registry(kind).all():
		if (def as NightContentDef).is_open(conditions.day, conditions.region):
			result.append(def as NightContentDef)
	result.sort_custom(
		func(a: NightContentDef, b: NightContentDef) -> bool: return String(a.id) < String(b.id)
	)
	return result


## Returns the points it spent.
func _choose_events(random: RandomNumberGenerator, recent: Array[StringName]) -> float:
	var tuning: TuningTable = Content.tuning(&"director")
	var left: float = budget * tuning.number("events.budget_share")
	var spent_points: float = 0.0
	var extra: float = (conditions.day - 1) / tuning.number("events.days_per_extra_event")
	for _slot: int in tuning.integer("events.first_night") + floori(extra):
		var taken: Array = events.map(func(event: Dictionary) -> String: return event["id"])
		var choices: Array[NightContentDef] = []
		for def: NightContentDef in _open(&"night_events"):
			if def.cost <= left and not def.id in recent and not String(def.id) in taken:
				choices.append(def)
		var chosen: NightEventDef = NightContentDef.pick(choices, random) as NightEventDef
		if chosen == null:
			break
		left -= chosen.cost
		spent_points += chosen.cost
		var from: float = _minute_of(chosen.from_hour)
		var minute: float = random.randf_range(from, maxf(_minute_of(chosen.to_hour), from))
		events.append({"minute": minute, "id": String(chosen.id), "done": false})
	return spent_points


func _choose_waves(random: RandomNumberGenerator, points: float) -> void:
	var tuning: TuningTable = Content.tuning(&"director")
	var extra: int = floori((conditions.day - 1) / tuning.number("waves.days_per_extra_wave"))
	var count: int = mini(
		tuning.integer("waves.first_night") + extra, tuning.integer("waves.maximum")
	)
	var choices: Array[NightContentDef] = _open(&"night_spawns")
	var growth: float = tuning.number("waves.growth")
	var shares: float = count + growth * count * (count - 1) / 2.0
	var first: float = tuning.number("waves.first_at_minutes")
	var last: float = tuning.number("waves.last_at_minutes")
	var jitter: float = tuning.number("waves.jitter_minutes")
	# What a wave cannot spend goes to the next one.
	var left: float = 0.0
	for index: int in count:
		left += points * (1.0 + growth * index) / shares
		var units_now: Dictionary = {}
		left -= _fill_wave(units_now, choices, left, random)
		if units_now.is_empty():
			continue
		var minute: float = lerpf(first, last, float(index) / maxi(count - 1, 1))
		minute += random.randf_range(0.0, jitter)
		waves.append({"minute": minute, "units": units_now, "done": false})


## Buys units until nothing fits any more. Returns the points spent.
func _fill_wave(
	units_now: Dictionary,
	choices: Array[NightContentDef],
	points: float,
	random: RandomNumberGenerator
) -> float:
	var left: float = points
	while true:
		var affordable: Array[NightContentDef] = []
		for def: NightContentDef in choices:
			var have: int = units_now.get(String(def.id), 0)
			# The small tolerance keeps rounding from losing the last unit.
			if def.cost <= left + 0.001 and have < (def as NightSpawnDef).max_per_wave:
				affordable.append(def)
		var chosen: NightContentDef = NightContentDef.pick(affordable, random)
		if chosen == null:
			break
		units_now[String(chosen.id)] = (units_now.get(String(chosen.id), 0) as int) + 1
		left -= chosen.cost
	return points - left


## An hour of the clock as minutes since nightfall.
static func _minute_of(clock_hour: float) -> float:
	var nightfall: float = Content.tuning(&"clock").number("phase_start.night")
	return fposmod(clock_hour - nightfall, GameClock.HOURS) * 60.0
