extends "res://tests/golden/first_playable/first_playable_view.gd"
## The same street through infected eyes. `params` also takes "load" and "phantom", the cell
## where a figure stands that is not there.


func golden_setup(params: Dictionary) -> void:
	# The case before this one may have left its player and a pause behind.
	Services.save.reset()
	GameFlow.force(GameFlow.State.PLAYING)
	super(params)
	var player: PlayerController = get_tree().get_first_node_in_group(Groups.PLAYER)
	player.rotation = params.get("facing", 0.0) as float
	# The pointer would turn the player.
	player.set_control_lock(&"golden", true)
	Settings.set_value(&"setting.interface.status_tag", "never")
	tree_exiting.connect(Settings.reset_to_default.bind(&"setting.interface.status_tag"))
	# Measured once a tick, but the look of daylight must be right at once.
	LightSensor.of(player).set_light(params.get("light", 0.0) as float, 0.0)
	MeterComponent.of(player, MeterComponent.VIRAL_LOAD).value = params["load"] as float
	var viral: ViralLoad = ViralLoad.of(player)
	viral.refresh()
	ViralScreen.current(get_tree()).snap()
	ViralVisions.current(get_tree()).process_mode = Node.PROCESS_MODE_DISABLED
	if params.has("phantom"):
		var at: Array = params["phantom"]
		var phantom: ViralPhantom = ViralPhantom.create(Layers.Level.STREET)
		phantom.position = (Vector2(at[0] as float, at[1] as float)) * Units.PER_METRE
		WorldRoot.current(get_tree()).level_container(Layers.Level.STREET).add_child(phantom)
