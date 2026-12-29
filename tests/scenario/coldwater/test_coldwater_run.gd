extends GutTest
## A real run in the valley, started the way the game starts one: the weather of its sky and the
## thicker fog between its trees.

const FOLDER: String = "user://test_coldwater"
const REGION: StringName = &"region.coldwater"
const RUN_SEED: int = 5

var _flow: FlowService = null
var _saves: SaveFiles = null
var _test_scene: Node = null
var _usual_folder: String = ""
var _usual_play: Array = []


func before_each() -> void:
	_flow = Services.other(&"flow") as FlowService
	_saves = Services.save as SaveFiles
	_usual_folder = _saves.folder
	_saves.folder = FOLDER
	_empty_folder()
	var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	_usual_play = [entry.resource_path, entry.params]
	RegionPlay.play_instead(REGION)
	_test_scene = get_tree().current_scene
	# The flow frees the current scene, which must not be the test runner.
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	await _flow.new_game(&"slot_1", RUN_SEED)


func after_each() -> void:
	Content.tuning(&"coldwater").clear_overrides()
	_flow.autosave.stop()
	var opened: Node = get_tree().current_scene
	if opened != null:
		opened.free()
	get_tree().current_scene = _test_scene
	GameFlow.force(GameFlow.State.BOOT)
	var entry: ExtensionEntry = Extensions.pick(&"scenes", &"play")
	entry.resource_path = _usual_play[0]
	entry.params = _usual_play[1]
	_empty_folder()
	_saves.reset()
	_saves.folder = _usual_folder
	RegionService.current().reset()
	GameClock.reset()


func _empty_folder() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER.path_join(file))


## An open cell on the ground wanted, forest or not.
func _find_cell(fill: RegionFill, is_forest: bool) -> Vector2i:
	for y: int in fill.size.y:
		for x: int in fill.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if fill.is_walkable(cell) and ColdwaterWeather.is_forest(fill, cell) == is_forest:
				return cell
	return -Vector2i.ONE


func test_the_sky_of_the_run_is_felt_and_the_forest_is_foggier() -> void:
	var play: RegionPlay = RegionPlay.current(get_tree())
	assert_eq(play.plan.def.id, REGION)
	Content.tuning(&"coldwater").override("weather.change_per_second", 100.0)
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	var trees_fog: float = Content.tuning(&"coldwater").number("weather.trees_fog")
	for is_forest: bool in [false, true]:
		var cell: Vector2i = _find_cell(play.fill, is_forest)
		play.player.call(&"place", play.plan.cell_to_world(cell), Layers.Level.STREET)
		await wait_physics_frames(3)
		var sky: Vector2 = ColdwaterWeather.sky_at(GameClock.total_minutes())
		var wanted: float = minf(sky.x + (trees_fog if is_forest else 0.0), 1.0)
		assert_almost_eq(lighting.fog, wanted, 0.02)
		assert_almost_eq(lighting.rain, sky.y, 0.02)
