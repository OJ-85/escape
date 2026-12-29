class_name NightConditions
extends RefCounted
## What decides how hard a night is, and the budget that follows from it.

const DEFAULT_REGION: String = "default"

var day: int = 1
var region: StringName = &""
## From 0 to 100.
var heat: float = 0.0
## From 0 to 100.
var viral_load: float = 0.0


static func create(
	on_day: int, in_region: StringName, with_heat: float = 0.0, with_viral_load: float = 0.0
) -> NightConditions:
	var result: NightConditions = NightConditions.new()
	result.day = maxi(on_day, 1)
	result.region = in_region
	result.heat = clampf(with_heat, 0.0, 100.0)
	result.viral_load = clampf(with_viral_load, 0.0, 100.0)
	return result


static func from_dict(data: Dictionary) -> NightConditions:
	return create(
		int(data["day"] as float),
		StringName(data["region"] as String),
		data["heat"] as float,
		data["viral_load"] as float
	)


func to_dict() -> Dictionary:
	return {"day": day, "region": String(region), "heat": heat, "viral_load": viral_load}


func from_days() -> float:
	var tuning: TuningTable = Content.tuning(&"director")
	return tuning.number("budget.first_night") + tuning.number("budget.per_day") * (day - 1)


## Each of these multiplies the budget.
func region_factor() -> float:
	var tuning: TuningTable = Content.tuning(&"director")
	var known: bool = tuning.table("budget.region").has(String(region))
	return tuning.number("budget.region." + (String(region) if known else DEFAULT_REGION))


func heat_factor() -> float:
	return 1.0 + Content.tuning(&"director").number("budget.full_heat_bonus") * heat / 100.0


func viral_factor() -> float:
	var bonus: float = Content.tuning(&"director").number("budget.full_viral_bonus")
	return 1.0 + bonus * viral_load / 100.0


## Points to spend in this night. A Husk costs one.
func budget() -> float:
	var points: float = from_days() * region_factor() * heat_factor() * viral_factor()
	return minf(points, Content.tuning(&"director").number("budget.maximum"))
