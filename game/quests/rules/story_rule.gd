class_name StoryRule
extends RefCounted
## Base of the scripts in the `story_conditions` and `story_effects` slots. One script may
## serve several entries: `rule` is the ID of the entry in use.


## For conditions.
func is_met(_rule: StringName, _args: Dictionary) -> bool:
	return false


## For effects.
func apply(_rule: StringName, _args: Dictionary) -> void:
	pass


static func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func player() -> Node2D:
	return QuestObjective.player()


static func inventory() -> InventoryComponent:
	return QuestObjective.inventory()


static func id_in(args: Dictionary, key: String) -> StringName:
	return StringName(args.get(key, "") as String)


static func count_in(args: Dictionary) -> int:
	return int(args.get("count", 1.0) as float)


static func is_between(value: float, args: Dictionary) -> bool:
	return value >= (args.get("min", -INF) as float) and value <= (args.get("max", INF) as float)
