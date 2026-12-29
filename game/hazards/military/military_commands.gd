extends RefCounted
## Console commands for the hazards of The Buffer.


func _init() -> void:
	Debug.register(&"mine", "mine", "Bury a mine two metres ahead of the player", _mine)
	Debug.register(&"patrol", "patrol", "Send a drone over the player", _patrol)


func _mine(_args: PackedStringArray) -> String:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var player: Node2D = tree.get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		return "There is no player"
	var ahead: Vector2 = Vector2.from_angle(player.global_rotation) * Units.m(2.0)
	var mine: MilitaryMine = MilitaryMine.create(Saveable.make_id("mine"))
	WorldRoot.current(tree).spawn(mine, player.global_position + ahead, LevelBody.level_of(player))
	return "One mine"


func _patrol(_args: PackedStringArray) -> String:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var found: Array[Node] = tree.root.find_children("*", "MilitaryPatrols", true, false)
	if found.is_empty():
		return "Patrols only fly while a run is played"
	var drone: HumanUnit = (found[0] as MilitaryPatrols).send()
	return "Nobody to look for" if drone == null else "On its way"
