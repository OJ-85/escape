extends Node
## A photographic survey, taken with capture.py under a fixed clock and software OpenGL.
## Cells are local to the landmark, so moving a building does not change the composition.

const PLACES: Dictionary = {
	"millrace":
	{
		"line_depot": Vector2i(15, 7),
		"church": Vector2i(22, 14),
		"firehouse": Vector2i(6, 11),
		"strip_mall": Vector2i(18, 20),
		"station": Vector2i(36, 28),
	},
	"brennock":
	{
		"bus_terminal": Vector2i(33, 21),
		"hospital": Vector2i(5, 30),
		"subway": Vector2i(25, 20),
		"hotel": Vector2i(10, 17),
		"tv_mast": Vector2i(17, 7),
	},
	"stacks":
	{
		"ferry_dock": Vector2i(16, 17),
		"rail_yard": Vector2i(42, 20),
		"campus": Vector2i(63, 7),
		"container_port": Vector2i(29, 17),
		"refinery": Vector2i(33, 20),
	},
	"coldwater":
	{
		"tanner_field": Vector2i(31, 20),
		"mine": Vector2i(20, 22),
		"sawmill": Vector2i(14, 18),
		"orchard_farm": Vector2i(19, 16),
		"choir_hall": Vector2i(21, 15),
	},
	"buffer":
	{
		"gavel_field": Vector2i(45, 24),
		"relay_station": Vector2i(21, 8),
		"motor_pool": Vector2i(5, 14),
		"trench_line": Vector2i(17, 18),
		"post_kestrel": Vector2i(10, 15),
	},
}
const HOURS: Dictionary[String, float] = {"noon": 12.0, "dusk": 21.8, "torch": 1.0}
const SCREENS: Dictionary[String, String] = {
	"inventory": "items/backpack",
	"conversation": "act1/wren",
	"menu": "ui/main_menu_1080p",
}
const Sheets = preload("res://tools/art/capture/sheets.gd")

var _out: String
var _photos: Dictionary = {}


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	_out = OS.get_cmdline_user_args()[0]
	ProjectSettings.set_setting("navigation/world/region_use_async_iterations", false)
	Settings.set_value(&"setting.interface.tutorial", false)
	Settings.set_value(&"setting.interface.clock", false)
	Debug.enabled = true
	await get_tree().process_frame
	for screen: String in SCREENS:
		await _screen(screen)
	await _sheets()
	for region: String in PLACES:
		await _region(region)
	var file: FileAccess = FileAccess.open(_out.path_join("photos.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(_photos, "\t", false))
	file.close()
	print("Survey complete")
	get_tree().quit()


func _screen(screen: String) -> void:
	# Use the game's existing fixtures but always draw the current build.
	var path: String = "res://tests/golden/%s.json" % SCREENS[screen]
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	seed(1)
	var scene: PackedScene = load(fixture["scene"] as String)
	var node: Node = scene.instantiate()
	add_child(node)
	node.call(&"golden_setup", fixture["params"])
	await _settle()
	await _take("interface-" + screen)
	node.queue_free()
	await get_tree().process_frame
	GameFlow.force(GameFlow.State.PLAYING)


func _sheets() -> void:
	seed(1)
	var sheets: Sheets = Sheets.new()
	add_child(sheets)
	sheets.bodies()
	await _take("bodies")
	sheets.clear()
	var sets: Dictionary = sheets.props()
	for item: String in sets:
		var ids: Array = sets[item]
		for start: int in range(0, ids.size(), Sheets.PER_PAGE):
			sheets.page(ids.slice(start, start + Sheets.PER_PAGE))
			await _take("props-%s-%02d" % [item, 1 + floori(float(start) / Sheets.PER_PAGE)])
			sheets.clear()
	sheets.queue_free()
	await get_tree().process_frame


func _region(region: String) -> void:
	seed(1)
	SeenRooms.current().load_state({})
	var scene: String = "region" if region == "buffer" else region
	var packed: PackedScene = load(SandboxIndex.find(region + "/" + scene))
	var sandbox: Sandbox = packed.instantiate()
	sandbox.show_hud = false
	sandbox.add_to_group(LightingSystem.PRESENTED_GROUP)
	add_child(sandbox)
	var weather: WeatherSystem = WeatherSystem.new()
	sandbox.add_child(weather)
	weather.hold(0.0, 0.0)
	var plan: RegionPlan = sandbox.get("plan")
	var post: PostStack = PostStack.new()
	post.region = plan.def.id
	sandbox.add_child(post)
	var torch: TorchLight = TorchLight.of(sandbox.player)
	# Keep the camera from easing forward between the first and last exposure.
	sandbox.player.set_physics_process(false)
	sandbox.player.rotation = 0.0
	for place: String in PLACES[region]:
		var landmark: RegionPlace = plan.place(StringName("location.%s.%s" % [region, place]))
		var cell: Vector2i = PLACES[region][place]
		var at: Vector2 = plan.cell_to_world(landmark.cell + cell)
		sandbox.player.call(&"place", at, Layers.Level.STREET)
		WorldStreamer.current(get_tree()).load_now(at)
		# Keep passers-by and flicker out of the comparison, as in the senses goldens.
		for infected: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
			infected.queue_free()
		for lamp: WorldLight in sandbox.find_children("*", "WorldLight", true, false):
			lamp.flicker = 0.0
			lamp.energy = lamp.brightness
		for phase: String in HOURS:
			GameClock.set_time(1, HOURS[phase])
			torch.lend(phase == "torch")
			await _settle()
			await _take("%s-%s-%s" % [region, place, phase])
	sandbox.queue_free()
	await get_tree().process_frame


func _settle() -> void:
	for frame: int in 10:
		await get_tree().process_frame


func _take(id: String) -> void:
	# Only draw the frames needed by the screen textures and lighting passes.
	RenderingServer.render_loop_enabled = true
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var path: String = _out.path_join(id + ".png")
	if image.save_png(path) != OK:
		push_error("Could not save " + path)
		return
	_photos[id] = measure(image.get_data())
	print(id)


## Same luma and black point as tools/validate/check_senses.py, over every RGB pixel.
static func measure(rgb: PackedByteArray) -> Dictionary:
	var total: int = 0
	var dark: int = 0
	for i: int in range(0, rgb.size(), 3):
		var luma: int = 299 * rgb[i] + 587 * rgb[i + 1] + 114 * rgb[i + 2]
		total += luma
		if luma < 16000:
			dark += 1
	var pixels: float = rgb.size() / 3.0
	return {"brightness": total / (pixels * 1000.0), "black": dark / pixels}
