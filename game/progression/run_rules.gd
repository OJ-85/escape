class_name RunRules
extends Node
## Factors that perks and difficulty modes put on tuning values, for as long as they apply.
## `RunRules.current()`.
##
## A tuning table keeps one override for each value, so everything that scales a value has to
## come together here.

const SERVICE: StringName = &"run_rules"

## Factors by "<feature>.<key>", for each source.
var _factors: Dictionary[StringName, Dictionary] = {}
## What a value was before it was scaled, by "<feature>.<key>".
var _plain: Dictionary[String, float] = {}


static func current() -> RunRules:
	return Services.other(SERVICE) as RunRules


## Replaces all factors of one source. An empty dictionary takes them back.
func set_factors(source: StringName, factors: Dictionary) -> void:
	_factors[source] = factors.duplicate()
	for path: String in factors:
		if not _plain.has(path):
			_plain[path] = _table(path).number(_key(path))
	for path: String in _plain:
		_table(path).override(_key(path), _plain[path] * factor_of(path))


## The product of what all sources do to one value.
func factor_of(path: String) -> float:
	var result: float = 1.0
	for factors: Dictionary in _factors.values():
		result *= factors.get(path, 1.0) as float
	return result


func _table(path: String) -> TuningTable:
	return Content.tuning(StringName(path.get_slice(".", 0)))


func _key(path: String) -> String:
	return path.substr(path.find(".") + 1)
