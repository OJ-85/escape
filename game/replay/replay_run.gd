class_name ReplayRun
extends RefCounted
## How a run went, as numbers: of the one being played, or of one that is over.

## The short name of its ending, or empty while it is being played.
var ending: StringName = &""
var day: int = 1
var run_seed: int = 0
var mode: StringName = RunMode.STANDARD
var has_open_clock: bool = false
## How many steps of New Game Plus it was played on. 0 is a run from nothing.
var plus: int = 0
var playtime_seconds: float = 0.0
## See ReplayStats.
var counts: Dictionary[StringName, int] = {}
var metres: float = 0.0
## False when it began before the game kept count.
var is_whole: bool = true
## Experience by tree and the IDs of the perks, as ProgressionSystem saves them.
var experience: Dictionary = {}
var perks: Array = []


func code() -> String:
	return ReplayCode.text_of(run_seed, mode, has_open_clock)


func count(what: StringName) -> int:
	return counts.get(what, 0)


func has_escaped() -> bool:
	var def: EndingDef = EndingDef.find(ending)
	return def != null and def.escaped


## Such as "The river, day 24".
func title() -> String:
	var def: EndingDef = EndingDef.find(ending)
	var name_key: StringName = def.title_key if def != null else &"replay.run.title"
	return Localization.text(
		&"replay.run.name", {"ending": Localization.text(name_key), "day": day}
	)


func to_dict() -> Dictionary:
	var saved_counts: Dictionary = {}
	for what: StringName in counts:
		saved_counts[String(what)] = counts[what]
	return {
		"ending": String(ending),
		"day": day,
		"seed": str(run_seed),
		"mode": String(mode),
		"open_clock": has_open_clock,
		"plus": plus,
		"playtime_seconds": playtime_seconds,
		"counts": saved_counts,
		"metres": metres,
		"whole": is_whole,
		"experience": experience,
		"perks": perks,
	}


static func from_dict(data: Dictionary) -> ReplayRun:
	var run: ReplayRun = ReplayRun.new()
	run.ending = StringName(data["ending"] as String)
	run.day = int(data["day"] as float)
	run.run_seed = (data["seed"] as String).to_int()
	run.mode = StringName(data["mode"] as String)
	run.has_open_clock = data["open_clock"] as bool
	run.plus = int(data["plus"] as float)
	run.playtime_seconds = data["playtime_seconds"] as float
	var saved_counts: Dictionary = data["counts"]
	for what: String in saved_counts:
		run.counts[StringName(what)] = int(saved_counts[what] as float)
	run.metres = data["metres"] as float
	run.is_whole = data["whole"] as bool
	run.experience = data["experience"] as Dictionary
	run.perks = data["perks"] as Array
	return run
