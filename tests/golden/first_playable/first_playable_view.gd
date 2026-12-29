extends Node
## Opens the first playable map without the menus, and stands the player somewhere in it.

const PLAY: PackedScene = preload("res://game/world/first_playable/first_playable.tscn")


## `params`: "at", the player's cell; "hour"; and "torch".
func golden_setup(params: Dictionary) -> void:
	var play: PlayScene = PLAY.instantiate()
	add_child(play)
	play.prepare(func(_share: float) -> void: pass)
	var at: Array = params["at"]
	(play.player as PlayerController).place(
		(Vector2(at[0] as float, at[1] as float) + Vector2.ONE * 0.5) * Units.PER_METRE,
		Layers.Level.STREET
	)
	GameClock.set_time(1, params["hour"] as float)
	TorchLight.of(play.player).switch(params.get("torch", false) as bool)
	# The picture is about light and art. Infected that walk would make it depend on timing.
	for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		infected.process_mode = Node.PROCESS_MODE_DISABLED
