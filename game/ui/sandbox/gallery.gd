class_name UiGallery
extends Node
## Opens one menu screen on its own, with made-up saved games. For screenshots and tests, and
## for looking at a menu without playing: make run ARGS="--sandbox=ui/gallery"

const BASE_HEIGHT: float = 1080.0


## Stands in for the flow service.
class FakeFlow:
	extends Object
	var calls: Array[Array] = []
	var can_save: bool = true

	func can_continue() -> bool:
		return true

	func continue_game() -> void:
		calls.append([&"continue_game"])

	func load_save(id: StringName) -> void:
		calls.append([&"load_save", id])

	func new_game(slot: StringName, _run_seed: int) -> void:
		calls.append([&"new_game", slot])

	func save_before_leaving() -> bool:
		return can_save

	func open_menu() -> void:
		calls.append([&"open_menu"])

	func quit_game() -> void:
		calls.append([&"quit_game"])


class FakeSave:
	extends RefCounted
	var id: StringName = &""
	var kind: StringName = &"autosave"
	var day: int = 1
	var hour: float = 6.0
	var playtime_seconds: float = 0.0
	var damaged: bool = false

	static func create(new_id: StringName, new_kind: StringName, at: Array[float]) -> FakeSave:
		var save: FakeSave = FakeSave.new()
		save.id = new_id
		save.kind = new_kind
		save.day = int(at[0])
		save.hour = at[1]
		save.playtime_seconds = at[2]
		return save


## Stands in for the save service.
class FakeSaves:
	extends Object
	var runs: Dictionary[StringName, Array] = {}

	func _init() -> void:
		var newest: FakeSave = FakeSave.create(&"a", &"autosave", [12.0, 21.5, 17700.0])
		var broken: FakeSave = FakeSave.create(&"b", &"manual", [11.0, 7.0, 16100.0])
		broken.damaged = true
		var oldest: FakeSave = FakeSave.create(&"c", &"keepsake", [7.0, 6.0, 9900.0])
		runs[&"slot_1"] = [newest, broken, oldest]
		runs[&"slot_3"] = [FakeSave.create(&"d", &"manual", [2.0, 23.25, 2400.0])]

	func saves_of(slot: StringName) -> Array:
		return runs.get(slot, [])

	func delete_run(slot: StringName) -> void:
		runs.erase(slot)


var menu: UiMainMenu = null
var flow: FakeFlow = FakeFlow.new()
var saves: FakeSaves = FakeSaves.new()

var _overridden: Array[StringName] = []


## Lays the interface out for 1080 lines and stretches it, as the game window does.
static func stretch(viewport: Viewport) -> void:
	var target: SubViewport = viewport as SubViewport
	if target == null:
		return
	var size: Vector2 = Vector2(target.size) * BASE_HEIGHT / target.size.y
	target.size_2d_override = Vector2i(size.round())
	target.size_2d_override_stretch = true


func _enter_tree() -> void:
	UiRun.fake_flow = flow
	UiRun.fake_saves = saves
	GameFlow.force(GameFlow.State.MENU)


func _ready() -> void:
	menu = UiMainMenu.new()
	add_child(menu)


func _exit_tree() -> void:
	for id: StringName in _overridden:
		Settings.reset_to_default(id)
	UiRun.fake_flow = null
	UiRun.fake_saves = null
	flow.free()
	saves.free()


## `screen` is one of the cases below. `category` picks a settings page. `glyphs` is a device
## or a gamepad family. `scale` sets the interface size until the case ends.
func golden_setup(params: Dictionary) -> void:
	stretch(get_viewport())
	(menu.backdrop.material as ShaderMaterial).set_shader_parameter(&"grain", 0.0)
	_use_glyphs(params.get("glyphs", "keyboard") as String)
	_override(UiLayer.SCALE, params.get("scale", 1.0))
	_override(UiContrast.SETTING, params.get("contrast", false))
	match params.get("screen", "main_menu"):
		"settings":
			var settings: UiSettingsScreen = UiSettingsScreen.new()
			menu.screen.push(settings)
			settings.open_category(StringName(params.get("category", "controls") as String))
		"new_game":
			menu.screen.push(UiSlotsScreen.create(true))
		"run_setup":
			menu.screen.push(UiRunSetupScreen.create(&"slot_1"))
		"opening":
			var opening: OpeningScreen = OpeningScreen.new()
			menu.screen.push(opening)
			for _line: int in Content.tuning(&"opening").integer("lines"):
				opening._show_next()
		"saves":
			menu.screen.push(UiSavesScreen.create(&"slot_1"))
		"confirm":
			menu.screen.push(
				UiConfirm.create(
					&"ui.saves.replace", &"ui.saves.replace_text", &"ui.saves.replace_action"
				)
			)
		"brightness":
			menu.screen.push(UiBrightnessScreen.new())
		"pause":
			menu.screen.push(UiPauseScreen.new())


func _use_glyphs(which: String) -> void:
	if which == "keyboard":
		UiService.current().use_keyboard()
		return
	UiService.current().use_gamepad(0)
	_override(UiService.GLYPHS, which)


## Changes a setting while this scene exists. Nothing is written to disk.
func _override(id: StringName, value: Variant) -> void:
	Settings.set_value(id, value)
	_overridden.append(id)
