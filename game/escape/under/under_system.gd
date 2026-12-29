class_name UnderSystem
extends Node
## The last step of the route Under: the gallery of the No. 6 mine that runs below the Line. Puts
## it below the pithead while the player is in it, lets its lamps fail and its air go bad, and
## brings the roof down after the third charge. A world system. See docs/features/under.md.

const GROUP: StringName = &"under_system"
const SECTION: StringName = &"under"
const ROUTE: StringName = &"route.under"
const FINALE: StringName = &"quest.under.finale"
## The old fan of the mine runs: good air, but it eats the current of the lamps.
const FAN: StringName = &"under.fan"
const FALLS: int = 3
const BELOW: Layers.Level = Layers.Level.BELOW
const TINT: StringName = &"den"
const MAP: String = "res://content/routes/under/under_gallery.tscn"
const SUITE: StringName = &"music.way_out"
const PLACES: String = "res://game/escape/under/places/%s.tscn"
## Places on the surface of Coldwater Valley, by the marker that each stands beside, and the
## step aside in metres.
const BESIDE: Dictionary[String, Array] = {
	"dynamo": [&"coldwater.mine.gate", Vector2(3.0, 0.0)],
	"sheet": [&"coldwater.company_row.graves", Vector2(0.4, 0.4)],
}
const GATE: StringName = &"coldwater.mine.gate"
const LOOK_SECONDS: float = 1.0

## What is left of the current in the lamps, by section.
var current_left: UnderCurrent = null
## Seconds of clean air in the packed filters.
var air_left: float = 0.0
var collapse: UnderCollapse = null

var _location: MapLocation = null
var _door: Vector2 = Vector2.ZERO
var _has_been_down: bool = false
var _blown: Array[int] = []
var _is_out: bool = false
## How far the roof had come down when the run was saved, or below zero.
var _saved_front: float = -1.0
var _sections: Dictionary[StringName, Rect2] = {}
var _crawls: Array[Rect2] = []
var _bad_air: Array[ViralAir] = []
var _is_in_bad_air: bool = false
var _has_places: bool = false
var _until_look: float = 0.0
var _tint: float = 0.0
var _fade: ColorRect = ColorRect.new()
var _tuning: TuningTable = Content.tuning(&"under")


static func current(tree: SceneTree) -> UnderSystem:
	return tree.get_first_node_in_group(GROUP) as UnderSystem


## The `size=<w>x<h>` of a marker, in cells.
static func size_of(marker: MapMarker) -> Vector2:
	var words: PackedStringArray = marker.text("size", "1x1").split("x")
	return Vector2(words[0].to_float(), words[1].to_float())


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_reset()
	_add_fade()
	Events.player.died.connect(_on_player_died)
	Events.progress.quest_changed.connect(_on_quest_changed)
	Services.save.register_section(SECTION, save_state, load_state)


func _physics_process(delta: float) -> void:
	_show_tint(delta)
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_SECONDS
		_put_places()
	if not is_open():
		return
	# Up the ladder, dead and awake elsewhere, or moved by a command: all of it is leaving.
	if not _holds_player():
		close()
		return
	if _is_out or not is_underway():
		return
	_run_lamps(delta)
	_run_air(delta)


# --- Asking


func is_open() -> bool:
	return _location != null


func is_underway() -> bool:
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	return escape != null and escape.state_of(ROUTE) == EscapeSystem.UNDERWAY


func is_blown(number: int) -> bool:
	return number in _blown


## The roof fall that the next charge is for. One more than there are once all are open.
func next_fall() -> int:
	return _blown.size() + 1


func charges_left() -> int:
	return FALLS - _blown.size()


func is_collapsing() -> bool:
	return collapse != null and not _is_out


## `down`, `fall_1` to `fall_3` or `out`. For the condition `under_step`.
func has_done(step: StringName) -> bool:
	match step:
		&"down":
			return _has_been_down
		&"out":
			return _is_out
	return is_blown(String(step).trim_prefix("fall_").to_int())


## The section of the gallery that the player is in, or empty.
func section_now() -> StringName:
	var player: Node2D = player_body()
	if player != null:
		for id: StringName in _sections:
			if _sections[id].has_point(player.global_position):
				return id
	return &""


func has_fan() -> bool:
	var quests: QuestLog = QuestLog.current(get_tree())
	return quests != null and quests.has_flag(FAN)


func is_in_bad_air() -> bool:
	return _is_in_bad_air


## The share of the packed filters that is left, from 0 to 1.
func air_share() -> float:
	return clampf(air_left / _full_air(), 0.0, 1.0)


func player_body() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


func infected_inside() -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.is_queued_for_deletion() or not is_open():
			continue
		if LevelBody.level_of(infected) != BELOW or infected.state == Infected.State.DEAD:
			continue
		if _location.bounds().has_point(infected.global_position):
			result.append(infected)
	return result


## The way that the collapse takes, in world coordinates.
func path() -> Curve2D:
	var corners: Array[MapMarker] = _location.markers(&"under_path")
	corners.sort_custom(
		func(a: MapMarker, b: MapMarker) -> bool: return a.text("n").to_int() < b.text("n").to_int()
	)
	var curve: Curve2D = Curve2D.new()
	for corner: MapMarker in corners:
		curve.add_point(corner.global_position())
	return curve


# --- Going in and out


## Takes the player from the hatch at `door` down into the gallery.
func enter(door: Vector2) -> void:
	if is_open():
		return
	var player: Node2D = player_body()
	open(door)
	# The gallery comes first, or its things would be drawn over whoever stands on them.
	WorldStreamer.current(get_tree()).load_now(door)
	player.global_position = door
	WorldRoot.current(get_tree()).change_level(player, BELOW)
	_fade.color.a = 1.0
	Services.audio.play_at(&"sfx.dens.enter", door, BELOW)
	if not _has_been_down:
		_has_been_down = true
		# Whoever is quick is down before the quest has noticed them at the pithead.
		QuestLog.current(get_tree()).finish_objective(FINALE, &"gate")
		Events.ui.toast_requested.emit(&"under.toast.down", {})
	_play_music()


## Builds the gallery so that its ladder is exactly below the hatch.
func open(door: Vector2) -> void:
	close()
	# While a save is being loaded, the flags of the story may come after this system.
	current_left.full = _lamp_seconds()
	_door = door
	_location = (load(MAP) as PackedScene).instantiate() as MapLocation
	# The bit of street is only there for the map checks, which start at an exit.
	_location.parts = _location.parts.filter(
		func(part: MapPart) -> bool: return part.level == BELOW
	)
	# The last location at a place is the one the player counts as being in.
	get_parent().get_parent().add_child(_location)
	_location.global_position = door - (Vector2(_ladder()) + Vector2.ONE * 0.5) * Units.PER_METRE
	for marker: MapMarker in _location.markers(&"under_section"):
		_sections[StringName(marker.text("section"))] = _area(marker)
	for marker: MapMarker in _location.markers(&"under_crawl"):
		_crawls.append(_area(marker))
	for marker: MapMarker in _location.markers(&"under_air"):
		_add_bad_air(_area(marker))
	var player: Node2D = player_body()
	if player != null and player.get(&"speed_modifiers") is Array:
		var factors: Array[Callable] = player.get(&"speed_modifiers")
		if not factors.has(crawl_factor):
			factors.append(crawl_factor)


## Takes the gallery away again. Everybody in it is remembered where they are.
func close() -> void:
	if not is_open():
		return
	for infected: Infected in infected_inside():
		var saveable: Saveable = infected.get_node("Saveable") as Saveable
		if saveable.respawn_scene != "":
			# Came to life in here. It has no place to come back to.
			saveable.mark_destroyed()
		infected.queue_free()
	_end_collapse()
	_location.queue_free()
	_location = null
	_sections.clear()
	_crawls.clear()
	_bad_air.clear()
	_is_in_bad_air = false
	var world: AudioWorld = AudioWorld.current(get_tree())
	if world != null:
		world.let_go_music()


## Up the ladder at the far end. The quest does the rest.
func get_out() -> void:
	if _is_out or not is_underway():
		return
	_is_out = true
	if collapse != null:
		collapse.stop()
	Services.audio.play_ui(&"sfx.dens.cleared")
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests != null:
		quests.refresh()


# --- What happens inside


func turn_relay(section: StringName) -> void:
	current_left.bonus = 1.0
	var companions: CompanionSystem = CompanionSystem.current(get_tree())
	if companions != null and companions.has_skill(&"repair"):
		current_left.bonus = _tuning.number("lamps.repair_bonus")
	current_left.turn(section, _tuning.numbers("lamps.turn_shares"))


func note_blown(number: int) -> void:
	if not is_blown(number):
		_blown.append(number)
	if number == FALLS and is_underway():
		start_collapse()


## The roof starts to come down. `from` is how far it had come, for a loaded game.
func start_collapse(from: float = 0.0) -> void:
	if collapse != null:
		return
	collapse = UnderCollapse.new(self, path())
	collapse.start_at(from)
	get_parent().add_child(collapse)
	Events.ui.toast_requested.emit(&"under.toast.collapse", {})
	_play_music()


func _end_collapse() -> void:
	if collapse != null:
		collapse.queue_free()
	collapse = null


func _run_lamps(delta: float) -> void:
	var here: StringName = section_now()
	if here != &"":
		current_left.start(here)
	for section: StringName in current_left.advance(delta):
		_go_dark(section)


## What sleeps in a section sleeps only as long as its lamps hum.
func _go_dark(section: StringName) -> void:
	if not _sections.has(section):
		return
	Services.audio.play_ui(&"sfx.under.lamps_out")
	Events.ui.toast_requested.emit(&"under.toast.dark", {})
	var alarm: NoiseEvent = NoiseEvent.new()
	alarm.position = player_body().global_position
	alarm.level = BELOW
	alarm.radius_m = _tuning.number("lamps.wake_m")
	for infected: Infected in infected_inside():
		if infected.state == Infected.State.DORMANT:
			if _sections[section].has_point(infected.global_position):
				infected.behaviour.hear(alarm, 1.0)


## Bad air uses the packed filters first. After that it raises the Viral Load like den air.
func _run_air(delta: float) -> void:
	_is_in_bad_air = false
	if has_fan():
		return
	for air: ViralAir in _bad_air:
		if air.covers(player_body().global_position, BELOW):
			_is_in_bad_air = true
	if not _is_in_bad_air or air_left <= 0.0:
		return
	air_left = maxf(air_left - delta, 0.0)
	if air_left <= 0.0:
		Events.ui.toast_requested.emit(&"under.toast.air", {})
		_refresh_air()


func _refresh_air() -> void:
	for air: ViralAir in _bad_air:
		air.points_per_second = (
			0.0 if air_left > 0.0 or has_fan() else _tuning.number("air.points_per_second")
		)


## The fan takes its share of what the dynamo gives.
func _lamp_seconds() -> float:
	var share: float = _tuning.number("fan.lamps") if has_fan() else 1.0
	return UnderCollapse.mode_value("lamps.seconds") * share


func _full_air() -> float:
	var need: RouteRequirement = RouteDef.find(ROUTE).need(&"filters")
	return need.count * UnderCollapse.mode_value("air.filter_seconds")


## Bent double below the low roof.
func crawl_factor() -> float:
	var player: Node2D = player_body()
	if is_open() and player != null:
		for area: Rect2 in _crawls:
			if area.has_point(player.global_position):
				return _tuning.number("crawl.speed")
	return 1.0


# --- Beginning and failing


func _reset() -> void:
	current_left = UnderCurrent.new(_lamp_seconds())
	air_left = _full_air()
	_has_been_down = false
	_blown.clear()
	_is_out = false
	_saved_front = -1.0
	_end_collapse()
	_refresh_air()


func _on_quest_changed(quest_id: StringName, state: StringName) -> void:
	if quest_id == FINALE and state in [QuestLog.ACTIVE, QuestLog.FAILED]:
		_reset()


## Whoever dies in the gallery has to plan the way out again. The bag stays packed.
func _on_player_died(_info: DamageInfo) -> void:
	if is_open() and is_underway():
		QuestLog.current(get_tree()).fail.call_deferred(FINALE)


# --- Saving


func save_state() -> Dictionary:
	return {
		"inside": is_open(),
		"door": [_door.x, _door.y],
		"down": _has_been_down,
		"blown": _blown.duplicate(),
		"out": _is_out,
		"lamps": current_left.save_state(),
		"air": air_left,
		"front": collapse.front if collapse != null else -1.0,
	}


func load_state(data: Dictionary) -> void:
	var was_open: bool = is_open()
	close()
	_reset()
	_has_been_down = data["down"] as bool
	for number: float in data["blown"]:
		_blown.append(int(number))
	_is_out = data["out"] as bool
	current_left.load_state(data["lamps"] as Dictionary)
	air_left = data["air"] as float
	_saved_front = data["front"] as float
	if data["inside"] as bool:
		var door: Array = data["door"]
		# The scene is still being put together when this is called.
		_reopen.call_deferred(Vector2(door[0] as float, door[1] as float), was_open)


func _reopen(door: Vector2, after_another: bool) -> void:
	if after_another:
		# Everybody from before has to be gone, or the new ones take themselves for already there.
		await get_tree().process_frame
	open(door)
	var player: Node2D = player_body()
	if player != null:
		WorldStreamer.current(get_tree()).load_now(player.global_position)
		player.get_parent().move_child(player, -1)
	if _saved_front >= 0.0:
		start_collapse(_saved_front)
	_play_music()


# --- Inside


func _holds_player() -> bool:
	var player: Node2D = player_body()
	# Between two worlds there may be nobody for a moment.
	if player == null:
		return true
	return (
		LevelBody.level_of(player) == BELOW and _location.bounds().has_point(player.global_position)
	)


func _ladder() -> Vector2i:
	for marker: MapMarker in _location.markers(&"link"):
		if marker.text("to") == "street":
			return marker.cell
	push_error("The gallery has no way in")
	return Vector2i.ZERO


## The area of a marker. It may begin `up` cells above it, because a marker needs floor.
func _area(marker: MapMarker) -> Rect2:
	var corner: Vector2 = marker.global_position() - Vector2.ONE * Units.PER_METRE / 2.0
	corner.y -= marker.text("up", "0").to_float() * Units.PER_METRE
	return Rect2(corner, size_of(marker) * Units.PER_METRE)


func _add_bad_air(area: Rect2) -> void:
	var air: ViralAir = ViralAir.new()
	air.size_m = area.size / Units.PER_METRE
	air.level = BELOW
	_location.add_child(air)
	air.global_position = area.get_center()
	_bad_air.append(air)
	_refresh_air()


## The hatch and the places of the steps before. The markers are known before their chunks load.
func _put_places() -> void:
	if _has_places:
		return
	var gate: StorySpot = StorySpot.find(get_tree(), GATE)
	if gate == null:
		return
	_has_places = true
	var world: WorldRoot = WorldRoot.current(get_tree())
	world.spawn(UnderEntrance.new(), gate.position, gate.level)
	for place: String in BESIDE:
		var spot: StorySpot = StorySpot.find(get_tree(), BESIDE[place][0] as StringName)
		if spot != null:
			var node: Node2D = (load(PLACES % place) as PackedScene).instantiate() as Node2D
			var aside: Vector2 = (BESIDE[place][1] as Vector2) * Units.PER_METRE
			world.spawn(node, spot.position + aside, spot.level)


func _play_music() -> void:
	var world: AudioWorld = AudioWorld.current(get_tree())
	if world == null or not is_underway():
		return
	if collapse != null:
		world.hold_music(SUITE, {&"tension": 0.6, &"chase": 1.0})
	else:
		world.hold_music(SUITE, {&"tension": 1.0})


func _show_tint(delta: float) -> void:
	var fade: float = _tuning.number("look.fade_seconds")
	_fade.color.a = move_toward(_fade.color.a, 0.0, delta / fade)
	_fade.visible = _fade.color.a > 0.0
	var wanted: float = _tuning.number("look.tint") if is_open() else 0.0
	if is_equal_approx(_tint, wanted):
		return
	_tint = move_toward(_tint, wanted, delta)
	var stack: PostStack = PostStack.current(get_tree())
	if stack != null:
		stack.set_tint(TINT, _tint)


func _add_fade() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.visible = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	add_child(layer)
