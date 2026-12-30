extends ScenarioTest
## Every screen works with a gamepad alone: something has the focus when it opens, the
## directions reach every button, and there is a way back. Uses the scenes that the golden
## pictures are taken of, so a new screen only needs its case in the list.

const CASES: Array[String] = [
	"crafting/bench",
	"dialogue/choices",
	"endings/credits",
	"endings/last_page",
	"endings/licences",
	"endings/unlocks",
	"endings/ways_out",
	"escape/board",
	"escape/summary",
	"guide/infected",
	"photo/plain",
	"progression/death",
	"progression/skills",
	"quests/journal",
	"replay/past",
	"replay/seed",
	"logs/help",
	"trade/deal",
	"ui/brightness",
	"ui/confirm",
	"ui/controls_xbox",
	"ui/main_menu_1080p",
	"ui/new_game",
	"ui/opening",
	"ui/pause",
	"ui/run_setup",
	"ui/saves",
	"ui/settings_1080p",
	"viral/choice",
	"weapons/bench",
	"worldmap/map",
	"worldmap/note_gamepad",
]
## B goes on into the game from the first, and from the other back to the map.
const STAYS_OPEN: Array[String] = ["ui/opening", "worldmap/note_gamepad"]
const SIDES: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]

var _scene: Node = null


func after_each() -> void:
	if is_instance_valid(_scene):
		_scene.free()
	GameFlow.force(GameFlow.State.PLAYING)
	UiService.current().use_keyboard()
	super.after_each()


func test_every_button_is_reached(case: String = use_parameters(CASES)) -> void:
	var screen: UiScreen = await _open(case)
	assert_not_null(screen, case)
	if screen == null:
		return
	var focused: Control = get_tree().root.gui_get_focus_owner()
	assert_not_null(focused, "%s: something has the focus" % case)
	if focused == null:
		return
	var reached: Dictionary[Control, bool] = _reached_from(focused)
	for node: Node in screen.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			assert_true(reached.has(control), "%s: %s" % [case, control.get("text")])
	if not screen.can_go_back or case in STAYS_OPEN:
		return
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_B
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_process_frames(3)
	assert_true(not is_instance_valid(screen) or not screen.is_active(), "%s: B leads back" % case)


func _open(case: String) -> UiScreen:
	var spec: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://tests/golden/%s.json" % case)
	)
	Services.save.reset()
	GameFlow.force(GameFlow.State.PLAYING)
	_scene = (load(spec["scene"] as String) as PackedScene).instantiate()
	get_tree().root.add_child(_scene)
	if _scene.has_method(&"golden_setup"):
		_scene.call(&"golden_setup", spec.get("params", {}))
	await wait_process_frames(15)
	for node: Node in _scene.find_children("*", "UiScreen", true, false):
		if (node as UiScreen).is_active():
			return node as UiScreen
	return null


func _reached_from(first: Control) -> Dictionary[Control, bool]:
	var reached: Dictionary[Control, bool] = {}
	var open: Array[Control] = [first]
	while not open.is_empty():
		var at: Control = open.pop_back()
		if at == null or reached.has(at):
			continue
		reached[at] = true
		for side: Side in SIDES:
			# These keep left and right for themselves.
			var keeps: bool = at is UiChoice or at is Slider
			if not keeps or side in [SIDE_TOP, SIDE_BOTTOM]:
				open.append(at.find_valid_focus_neighbor(side))
	return reached
