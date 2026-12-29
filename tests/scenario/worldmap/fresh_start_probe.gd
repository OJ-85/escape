extends Node
## Runs in a process of its own, because anything a test has touched before hides the fault: starts
## the game as a player does, presses M and reports. `-- new` starts a run, `-- continue` goes on.

const FOLDER: String = "user://test_fresh_start"
const TIME_LIMIT_MS: int = 60000


func _ready() -> void:
	# The root is still adding this node. The flow frees the current scene, which must not be it.
	await get_tree().process_frame
	get_tree().current_scene = null
	(Services.save as SaveFiles).folder = FOLDER
	GameFlow.force(GameFlow.State.MENU)
	var flow: FlowService = Services.other(&"flow") as FlowService
	if "continue" in OS.get_cmdline_user_args():
		await flow.continue_game()
	else:
		await flow.new_game(&"slot_1", 3)
	var deadline: int = Time.get_ticks_msec() + TIME_LIMIT_MS
	while GameFlow.state != GameFlow.State.PLAYING and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	await _press_m()
	var maps: Array[Node] = get_tree().root.find_children("*", "WorldMapScreen", true, false)
	var map: WorldMapService = WorldMapService.current()
	var is_drawn: bool = map.plan != null and map.record().is_explored(map.player_cell())
	print("PROBE map_open=%s explored=%s" % [not maps.is_empty(), is_drawn])
	flow.autosave.save_now()
	get_tree().quit()


func _press_m() -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = KEY_M
		event.keycode = KEY_M
		event.pressed = down
		Input.parse_input_event(event)
		for _frame: int in 5:
			await get_tree().process_frame
