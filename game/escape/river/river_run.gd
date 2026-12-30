class_name RiverRun
extends Node
## One per world. Takes the player onto the water and back: opens the course, puts everybody
## aboard, decides what the night is like, and says how the trip ended. See docs/features/river.md.

const GROUP: StringName = &"river_run"
const SECTION: StringName = &"river_run"
const SOURCE: StringName = &"river"
const ROUTE: StringName = &"route.river"
const DOCK_REGION: StringName = &"region.stacks"
const BLACKOUT: StringName = &"river.blackout"
## The crew of the boom has been paid to look the other way.
const PAID: StringName = &"river.boom_paid"
## Remembered for the endings: what the night of the escape was like.
const RAN_STORM: StringName = &"river.ran_storm"
const RAN_DARK: StringName = &"river.ran_dark"
## Raised when a course ends in some way. Quests wait for them.
const RESULT_FLAGS: Dictionary[StringName, Dictionary] = {
	&"night":
	{
		&"finished": &"river.out",
		&"wrecked": &"river.wrecked",
		&"left": &"river.wrecked",
	},
	&"trial":
	{
		&"finished": &"river.trialled",
		&"wrecked": &"river.trial_lost",
		&"left": &"river.trial_lost",
	},
}

## The name of the open course, or empty.
var course_name: StringName = &""
var course: RiverCourse = null
var boat: Boat = null
var is_storm: bool = false
var is_blackout: bool = false
var alarm: RiverAlarm = null

## Where the player goes when the trip is over.
var _shore: Vector2 = Vector2.ZERO
var _is_ending: bool = false
var _holds_weather: bool = false
## A loaded trip that waits for the player. Empty while there is none.
var _resuming: StringName = &""
var _time: float = 0.0
var _until_look: float = 0.0
var _is_strewn: bool = false
## Craft that put out because of the noise, and the seconds until the next may.
var _launched: int = 0
var _until_launch: float = 0.0
var _fade: ColorRect = null
var _dark: float = 0.0
var _tuning: TuningTable = Content.tuning(&"river")


static func current(tree: SceneTree) -> RiverRun:
	return tree.get_first_node_in_group(GROUP) as RiverRun


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_add_fade()
	Services.save.register_section(SECTION, save_state, load_state)


func is_open() -> bool:
	return course_name != &""


## Whether the river can be run tonight. Once out there, morning does not turn a boat back.
func has_cover() -> bool:
	if is_open() or RiverStorms.is_storm(GameClock.day()):
		return true
	return _has_flag(BLACKOUT) or _has_flag(PAID)


## Sets off. The player comes back to `shore`, which is where they stand unless told otherwise.
func start(new_course: StringName, shore: Vector2 = Vector2.INF) -> void:
	close()
	_resuming = &""
	var player: PlayerController = _player()
	_shore = shore if shore.is_finite() else player.global_position
	course_name = new_course
	_is_ending = false
	_time = 0.0
	is_blackout = _has_flag(BLACKOUT) and not is_harmless()
	is_storm = RiverStorms.is_storm(GameClock.day()) and not is_harmless()
	course = RiverCourse.new()
	add_child(course)
	var at: Array[float] = _tuning.numbers("place_m")
	var names: Array = _tuning.table("courses.%s" % course_name)["maps"]
	course.build(get_parent().get_parent(), names, Vector2(at[0], at[1]) * Units.PER_METRE)
	if is_blackout:
		for map: MapLocation in course.maps:
			MilitarySystem.current(get_tree()).cut(map.location_id)
	if _has_flag(PAID) and not is_harmless():
		course.asleep = course.maps.back() as MapLocation
		MilitarySystem.current(get_tree()).cut(course.asleep.location_id)
	_launch_boat(player)
	WorldStreamer.current(get_tree()).load_now(boat.global_position)
	alarm = RiverAlarm.new(_tuning.table("alarm"))
	_is_strewn = is_harmless()
	_launched = 0
	_until_launch = 0.0
	course.launch(is_blackout, StringName(str(GameClock.day())))
	_set_surroundings(true)
	_fade.color.a = 1.0
	_dark = 0.0
	RiverEvents.bus().run_started.emit(course_name)


## Ends the trip in one of the ways in RiverEvents. The picture goes dark first.
func finish(result: StringName) -> void:
	if not is_open() or _is_ending:
		return
	_is_ending = true
	_dark = 1.0
	if result != RiverEvents.LEFT:
		await get_tree().create_timer(_tuning.number("fade_seconds") + 0.3, false).timeout
	# Loading a save in this second has already taken the trip away.
	if not is_open() or not _is_ending:
		return
	var ended: StringName = course_name
	var player: PlayerController = _player()
	close()
	if result != RiverEvents.LEFT:
		player.place(_shore, Layers.Level.STREET)
		WorldStreamer.current(get_tree()).load_now(_shore)
	if result == RiverEvents.WRECKED:
		_wash_ashore(player)
	if ended == &"night" and result != RiverEvents.FINISHED:
		_lose_fuel()
	if ended == &"night" and result == RiverEvents.FINISHED:
		_set_flag(RAN_STORM, is_storm)
		_set_flag(RAN_DARK, is_blackout)
	_set_flag(RESULT_FLAGS[ended][result] as StringName, true)
	RiverEvents.bus().run_ended.emit(ended, result)


## Takes the water away. The player stays where they are.
func close() -> void:
	if not is_open():
		return
	course_name = &""
	_is_ending = false
	_dark = 0.0
	if is_instance_valid(boat):
		boat.leave()
		boat.queue_free()
	boat = null
	course.clear()
	course = null
	_set_surroundings(false)


func _physics_process(delta: float) -> void:
	_fade.color.a = move_toward(_fade.color.a, _dark, delta / _tuning.number("fade_seconds"))
	_fade.visible = _fade.color.a > 0.0
	if not is_open():
		_show_storm(_is_storm_at_dock(), false)
	if not is_open() or _is_ending:
		return
	var player: PlayerController = _player()
	# Between two worlds there may be nobody for a moment.
	if player == null:
		return
	if not course.bounds().has_point(player.global_position):
		finish(RiverEvents.LEFT)
		return
	_time += delta
	if not _is_strewn:
		_is_strewn = true
		var count: int = _tuning.integer("flotsam.storm" if is_storm else "flotsam.calm")
		course.strew(count, _tuning.table("flotsam"))
	_move_water()
	_listen(delta)
	_keep_puddles_off()
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = 0.25
		_look_after()
	if course.pass_gates(boat.global_position):
		finish(RiverEvents.FINISHED)


## The river runs to the right. A storm also throws the boat about.
func _move_water() -> void:
	var flow: Vector2 = Vector2(Units.m(_tuning.number("current_mps")), 0.0)
	if is_harmless():
		flow = Vector2.ZERO
	if is_storm:
		var turn: float = TAU * _time / _tuning.number("storm.wave_seconds")
		var wave: Vector2 = Vector2(sin(turn * 0.63), sin(turn) + 0.5 * sin(turn * 2.3))
		flow += wave * Units.m(_tuning.number("storm.wave_mps"))
	boat.current = flow
	for unit: RiverPatrol in course.craft:
		# They hold their round against the river, but not against the waves.
		unit.current = flow - Vector2(Units.m(_tuning.number("current_mps")), 0.0)
	for thing: Flotsam in course.flotsam:
		thing.current = flow


## The shore hears an engine at full ahead long before it sees the boat.
func _listen(delta: float) -> void:
	if is_harmless():
		return
	var was_raised: bool = alarm.is_raised
	alarm.step(boat.motor.gear, boat.noise_scale, delta)
	_until_launch -= delta
	if alarm.is_raised and _until_launch <= 0.0 and _launched < _tuning.integer("alarm.craft"):
		_until_launch = _tuning.number("alarm.craft_seconds")
		_launched += 1
		course.launch_ahead(boat.global_position, _tuning.number("alarm.craft_ahead_m"))
	if alarm.is_raised != was_raised:
		var line: StringName = &"river.line.heard" if alarm.is_raised else &"river.line.lost_us"
		_say(line)


func _say(line: StringName) -> void:
	Events.ui.subtitle_requested.emit(&"main.kowal.name", line, _tuning.number("line_seconds"))


func _look_after() -> void:
	var hunted: bool = false
	for unit: HumanUnit in course.guards():
		unit.provoke()
		var machine: HumanMachine = unit as HumanMachine
		hunted = hunted or (machine != null and machine.alert == HumanMachine.Alert.CERTAIN)
	if alarm.is_raised:
		hunted = true
		course.call_craft(boat.global_position, boat.velocity, _tuning.number("alarm.call_m"))
	if not is_harmless():
		var layers: Dictionary[StringName, float] = {&"tension": 1.0}
		if hunted:
			layers[&"chase"] = 1.0
		_hold_music(layers)
	var line: StringName = course.line_at(boat.global_position)
	if line != &"":
		_say(line)


func _launch_boat(player: PlayerController) -> void:
	boat = (load(Boat.SCENE) as PackedScene).instantiate() as Boat
	WorldRoot.current(get_tree()).spawn(boat, course.start(), Layers.Level.STREET)
	if is_harmless():
		boat.health.modifiers.append(func(info: DamageInfo) -> void: info.amount = 0.0)
	elif _somebody_can(&"repair"):
		boat.health.max_health *= _tuning.number("hull_with_repair")
		boat.health.health = boat.health.max_health
	if is_storm:
		boat.noise_scale = _tuning.number("storm.noise_scale")
	boat.bumped.connect(_on_bumped)
	boat.wrecked.connect(finish.bind(RiverEvents.WRECKED))
	player.place(boat.global_position, Layers.Level.STREET)
	boat.board(player)
	boat.look.seat(&"npc.main.kowal", Vector2(-1.9, 0.0))
	if not is_harmless():
		_seat_companions()
	# Whoever stands in a boat is drawn over it.
	player.get_parent().move_child(player, -1)


func _seat_companions() -> void:
	var seats: Array[Vector2] = [Vector2(-1.3, -0.5), Vector2(-1.3, 0.5), Vector2(1.6, -0.4)]
	seats.append_array([Vector2(1.6, 0.4), Vector2(2.1, 0.0), Vector2(-2.2, 0.5)])
	var system: CompanionSystem = CompanionSystem.current(get_tree())
	if system == null:
		return
	var number: int = 0
	for state: CompanionState in system.with_us():
		if number < seats.size() and not state.is_dead:
			boat.look.seat(state.def.npc, seats[number])
			number += 1


## The whole view is water, so more of it is shown. No horde comes over the river either.
func _set_surroundings(on_water: bool) -> void:
	var player: PlayerController = _player()
	if player != null:
		if on_water:
			player.camera.set_zoom_factor(SOURCE, _tuning.number("zoom"))
		else:
			player.camera.clear_zoom_factor(SOURCE)
	var director: NightDirector = NightDirector.current(get_tree())
	if director != null:
		director.process_mode = (
			Node.PROCESS_MODE_DISABLED if on_water else Node.PROCESS_MODE_INHERIT
		)
	_show_storm(is_storm and on_water)
	if not on_water:
		var audio: AudioWorld = AudioWorld.current(get_tree())
		if audio != null:
			audio.let_go_music()


## Out here the ground is water, and it would look odd with puddles on it.
func _keep_puddles_off() -> void:
	var weather: WeatherSystem = WeatherSystem.current(get_tree())
	if weather != null:
		weather.wetness = 0.0


## The storm hangs over the dock from dusk, so that nobody has to be told twice to go.
func _is_storm_at_dock() -> bool:
	var is_late: bool = GameClock.is_night() or GameClock.phase() == &"dusk"
	return (
		is_late
		and RegionService.current().region_id == DOCK_REGION
		and RiverStorms.is_storm(GameClock.day())
	)


## Out on the water it is there at once. At the dock it comes and goes slowly.
func _show_storm(is_wanted: bool, at_once: bool = true) -> void:
	var weather: WeatherSystem = WeatherSystem.current(get_tree())
	if is_wanted == _holds_weather:
		return
	_holds_weather = is_wanted
	var fog: float = _tuning.number("storm.fog") if is_wanted else 0.0
	var rain: float = _tuning.number("storm.rain") if is_wanted else 0.0
	if at_once:
		# Where nobody decides about the weather, as in a sandbox, this is all there is.
		LightingSystem.current(get_tree()).set_weather(fog, rain)
	if weather == null:
		return
	if is_wanted:
		weather.hold(fog, rain)
	else:
		weather.let_go()
	if at_once:
		weather.settle()


func _hold_music(layers: Dictionary[StringName, float]) -> void:
	var audio: AudioWorld = AudioWorld.current(get_tree())
	if audio != null:
		audio.hold_music(&"music.way_out", layers)


func _wash_ashore(player: PlayerController) -> void:
	var health: HealthComponent = HealthComponent.of(player)
	health.health = minf(health.health, health.max_health * _tuning.number("ashore.health_share"))
	GameClock.advance(_tuning.number("ashore.hours") * 60.0)
	Events.ui.toast_requested.emit(
		&"river.toast.wrecked", {"count": _tuning.integer("ashore.fuel_lost")}
	)


func _on_bumped(_speed_mps: float) -> void:
	if not is_harmless():
		alarm.bump(boat.noise_scale)


## The cans go down with the boat. Some of them float.
func _lose_fuel() -> void:
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	if escape != null:
		escape.lose(ROUTE, &"fuel", _tuning.integer("ashore.fuel_lost"))


func _somebody_can(skill: StringName) -> bool:
	var system: CompanionSystem = CompanionSystem.current(get_tree())
	if system == null:
		return false
	return system.with_us().any(
		func(state: CompanionState) -> bool: return state.def.skill == skill
	)


func is_harmless() -> bool:
	return _tuning.table("courses.%s" % course_name)["harmless"] as bool


func _has_flag(flag: StringName) -> bool:
	var quests: QuestLog = QuestLog.current(get_tree())
	return quests != null and quests.has_flag(flag)


func _set_flag(flag: StringName, value: bool) -> void:
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests != null:
		quests.set_flag(flag, value)


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as PlayerController


# --- Saving


func save_state() -> Dictionary:
	var course_id: StringName = course_name if is_open() else _resuming
	return {"course": String(course_id), "shore": [_shore.x, _shore.y]}


## A trip that was saved half way begins again at its start.
func load_state(data: Dictionary) -> void:
	close()
	_resuming = &""
	var course_id: String = data["course"]
	if course_id == "" or not _tuning.table("courses").has(course_id):
		return
	var shore: Array = data["shore"]
	_shore = Vector2(shore[0] as float, shore[1] as float)
	_resuming = StringName(course_id)
	# The scene is still being put together when this is called.
	_resume.call_deferred(_resuming)


## A real load creates the player several frames after the systems of the world.
func _resume(course_id: StringName) -> void:
	await get_tree().process_frame
	while _player() == null:
		await get_tree().process_frame
	if _resuming == course_id and not is_open():
		start(course_id, _shore)


func _add_fade() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.visible = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	add_child(layer)
