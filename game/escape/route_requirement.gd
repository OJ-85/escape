class_name RouteRequirement
extends RefCounted
## One thing that a route needs: an item that is packed at the board, or conditions.

var id: StringName = &""
## &"gear", &"ally", &"knowledge" or &"condition".
var kind: StringName = &""
var text_key: StringName = &""
var hint_key: StringName = &""
## Who can help with it, or empty.
var faction: StringName = &""
## Empty when it depends on `when`.
var item: StringName = &""
var count: int = 1
## About how many in-game hours it takes. 0 for the usual guess.
var hours: float = 0.0
var when: Array[Dictionary] = []


static func from_dict(data: Dictionary) -> RouteRequirement:
	var result: RouteRequirement = RouteRequirement.new()
	result.id = StringName(data["id"] as String)
	result.kind = StringName(data["kind"] as String)
	result.text_key = StringName(data["text_key"] as String)
	result.hint_key = StringName(data.get("hint_key", "") as String)
	result.faction = StringName(data.get("faction", "") as String)
	result.item = StringName(data.get("item", "") as String)
	result.count = int(data.get("count", 1.0) as float)
	result.hours = data.get("hours", 0.0) as float
	result.when.assign(data.get("when", []) as Array)
	return result
