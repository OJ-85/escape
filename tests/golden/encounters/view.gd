extends Node
## Stands the player beside one encounter. `params`: "encounter", "region" and "hour".

const REGION: PackedScene = preload("res://game/encounters/sandbox/encounters.tscn")


func golden_setup(params: Dictionary) -> void:
	var sandbox: Sandbox = REGION.instantiate()
	sandbox.set(&"region_id", StringName("region." + (params["region"] as String)))
	sandbox.start_hour = params["hour"]
	sandbox.clock_running = false
	sandbox.show_hud = false
	add_child(sandbox)
	var director: EncounterDirector = sandbox.get(&"director")
	director.picker.next_at = INF
	var id: StringName = StringName("encounter." + (params["encounter"] as String))
	director.begin(Content.registry(EncounterPicker.KIND).get_def(id) as EncounterDef)
	var beside: Vector2 = director.stage.at + Vector2(0, Units.m(2.0))
	sandbox.player.call(&"place", beside, Layers.Level.STREET)
	WorldStreamer.current(get_tree()).load_now(beside)
	for group: StringName in [Groups.INFECTED, Groups.HUMAN]:
		for node: Node in get_tree().get_nodes_in_group(group):
			node.process_mode = Node.PROCESS_MODE_DISABLED
	# Lamps flicker from a random start, which would make every picture differ.
	for lamp: WorldLight in find_children("*", "WorldLight", true, false):
		lamp.flicker = 0.0
		lamp.energy = lamp.brightness
