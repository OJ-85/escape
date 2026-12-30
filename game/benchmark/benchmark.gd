class_name Benchmark
extends Node
## Plays through every region by itself, measures the frames and writes a report.
## Starts with `-- --benchmark`. See docs/features/benchmark.md.

const START: String = "--benchmark"
const FOLDER: String = "user://benchmark"
const SLOT: StringName = &"slot_1"
const CROWD: String = "crowd"
const DRAWS: String = "draws"
const SEED: int = 1
const DAY: float = 13.0
const NIGHT: float = 23.5

var report: BenchmarkReport = BenchmarkReport.new()
## Tests shorten it.
var pace: float = 1.0
var _sign: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for argument: String in OS.get_cmdline_user_args():
		if argument == START or argument.begins_with(START + "="):
			_run_and_quit.call_deferred(argument.trim_prefix(START).trim_prefix("="))


## `what` is empty for everything, or names such as `stacks,crowd`, or `draws` to only count
## what is drawn in every place, which needs no fast graphics.
func run(what: String) -> void:
	var saves: SaveFiles = Services.save as SaveFiles
	var usual_folder: String = saves.folder
	# The player's own runs stay as they are.
	saves.folder = FOLDER.path_join("saves")
	var view: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var usual_sync: DisplayServer.VSyncMode = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var usual_limit: int = Engine.max_fps
	Engine.max_fps = 0
	report.describe_machine(get_window())
	var wanted: PackedStringArray = what.split(",", false)
	var regions: Array[StringName] = []
	for def: ContentDef in Content.registry(&"regions").all():
		var short: String = String(def.id).get_slice(".", 1)
		if wanted.is_empty() or wanted == PackedStringArray([DRAWS]) or short in wanted:
			regions.append(def.id)
	for region: StringName in regions:
		_say(region)
		if DRAWS in wanted:
			await _count_draws(region)
		else:
			await _measure_region(region)
	if wanted.is_empty() or CROWD in wanted:
		await _measure_crowds()
	RenderingServer.viewport_set_measure_render_time(view, false)
	DisplayServer.window_set_vsync_mode(usual_sync)
	Engine.max_fps = usual_limit
	saves.folder = usual_folder


func _run_and_quit(what: String) -> void:
	while GameFlow.state != GameFlow.State.MENU:
		await get_tree().process_frame
	# The menu is still fading in, and the flow refuses a new game until it is there.
	await get_tree().create_timer(1.0).timeout
	_show_sign()
	await run(what)
	var path: String = report.write(FOLDER)
	print(report.text())
	if path == "":
		push_error("The benchmark could not write its report")
	elif DisplayServer.get_name() != "headless" and DRAWS not in what:
		OS.shell_show_in_file_manager(ProjectSettings.globalize_path(path))
	get_tree().quit(0 if path != "" else 1)


# --- Parts


func _measure_region(region: StringName) -> void:
	var label: String = String(region).get_slice(".", 1)
	var play: RegionPlay = await _open(region)
	GameClock.set_time(3, DAY)
	await _walk(play, "%s, walk by day" % label, 15.0)
	GameClock.set_time(3, NIGHT)
	var weather: WeatherSystem = WeatherSystem.current(get_tree())
	if weather != null:
		weather.hold(0.6, 1.0)
		weather.settle()
	await _walk(play, "%s, walk in a wet night" % label, 15.0)
	await _fight(play, "%s, 60 hunters in a wet night" % label, 0, 60)
	if weather != null:
		weather.let_go()


## Along the places of the region, at the speed of a sprint.
func _walk(play: RegionPlay, label: String, seconds: float) -> void:
	await _wait(1.0)
	var at: Vector2 = _entrance(play, play.plan.places[0])
	play.player.call(&"place", at, Layers.Level.STREET)
	await _wait(1.0)
	var next: int = 1
	var meter: BenchmarkMeter = BenchmarkMeter.new()
	var left: float = seconds * pace
	meter.start()
	while left > 0.0:
		await get_tree().process_frame
		meter.tick(get_viewport().get_viewport_rid())
		var delta: float = get_process_delta_time()
		left -= delta
		var target: Vector2 = _entrance(play, play.plan.places[next % play.plan.places.size()])
		at = at.move_toward(target, Units.m(6.0) * delta)
		play.player.global_position = at
		if at.is_equal_approx(target):
			next += 1
	report.parts[label] = meter.result()


## A growing crowd hunts the player at night.
func _measure_crowds() -> void:
	_say(&"crowd")
	var regions: Array[ContentDef] = Content.registry(&"regions").all()
	var play: RegionPlay = await _open(regions[0].id)
	GameClock.set_time(3, NIGHT)
	var there: int = 0
	for size: int in [0, 30, 60, 90, 150]:
		await _fight(play, "crowd of %d" % size, there, size)
		there = size


## Fills up the crowd around the player from `there` to `size`, and sets it on the player.
func _fight(play: RegionPlay, label: String, there: int, size: int) -> void:
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	for index: int in range(there, size):
		var way: Vector2 = Vector2.from_angle(index * 2.4) * Units.m(6.0 + index % 7)
		system.spawn(&"enemy.husk", play.player.global_position + way, Layers.Level.STREET)
	await _wait(0.5)
	_hunt(play.player)
	await _wait(1.0)
	var meter: BenchmarkMeter = BenchmarkMeter.new()
	var left: float = 8.0 * pace
	meter.start()
	while left > 0.0:
		await get_tree().process_frame
		meter.tick(get_viewport().get_viewport_rid())
		left -= get_process_delta_time()
	report.parts[label] = meter.result()


func _hunt(player: Node2D) -> void:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.perception == null:
			continue
		if infected.global_position.distance_to(player.global_position) < Units.m(20.0):
			infected.perception.alert_to(player)
			infected.set_state(Infected.State.CHASE)


## Draws only a few frames in each place, so it also finishes without a graphics card.
func _count_draws(region: StringName) -> void:
	RenderingServer.render_loop_enabled = false
	var play: RegionPlay = await _open(region)
	var meter: BenchmarkMeter = BenchmarkMeter.new()
	for hour: float in [DAY, NIGHT]:
		GameClock.set_time(3, hour)
		for place: RegionPlace in play.plan.places:
			play.player.call(&"place", _entrance(play, place), Layers.Level.STREET)
			await _wait(0.5)
			RenderingServer.render_loop_enabled = true
			meter.start()
			for _frame: int in 3:
				await get_tree().process_frame
				meter.tick(get_viewport().get_viewport_rid())
			RenderingServer.render_loop_enabled = false
	RenderingServer.render_loop_enabled = true
	report.parts["%s, every place" % String(region).get_slice(".", 1)] = meter.result()


# --- Helpers


func _open(region: StringName) -> RegionPlay:
	var flow: FlowService = Services.other(&"flow") as FlowService
	RegionPlay.play_instead(region)
	await flow.new_game(SLOT, SEED)
	var play: RegionPlay = RegionPlay.current(get_tree())
	HealthComponent.of(play.player).invulnerable = true
	return play


static func _entrance(play: RegionPlay, place: RegionPlace) -> Vector2:
	return play.plan.cell_to_world(place.cell + place.info().exits[0])


func _wait(seconds: float) -> void:
	var left: float = seconds * pace
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _show_sign() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_sign = Label.new()
	_sign.position = Vector2(24, 24)
	_sign.add_theme_font_size_override(&"font_size", 28)
	_sign.add_theme_constant_override(&"outline_size", 8)
	_sign.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_sign)


func _say(what: StringName) -> void:
	if _sign != null:
		_sign.text = tr(&"benchmark.running").format({"part": String(what).get_slice(".", 1)})
