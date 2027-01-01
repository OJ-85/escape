class_name DenSystem
extends Node
## One per world. Puts the inside of a den below its shell while the player is in it, listens
## for noise that wakes the pack, and remembers which dens are cleared.

const GROUP: StringName = &"den_system"
const SECTION: StringName = &"dens"
const BELOW: Layers.Level = Layers.Level.BELOW
const TINT: StringName = &"den"

## The den the player is in, or null.
var def: DenDef = null
var unrest: DenUnrest = DenUnrest.new()
var power: DenPower = DenPower.new()

var _states: Dictionary[StringName, DenState] = {}
## The inside of the open den.
var _location: MapLocation = null
var _air: ViralAir = null
## Where the way in is, in the world.
var _door: Vector2 = Vector2.ZERO
var _tint: float = 0.0
var _fade: ColorRect = null
var _tuning: TuningTable = Content.tuning(&"dens")


static func current(tree: SceneTree) -> DenSystem:
	return tree.get_first_node_in_group(GROUP) as DenSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Events.senses.noise_emitted.connect(_on_noise)
	Events.combat.entity_died.connect(_on_died)
	(Events.domain(&"world_map") as WorldMapEvents).chunk_loaded.connect(_on_chunk_loaded)
	_add_fade()
	Services.save.register_section(SECTION, save_state, load_state)


func _physics_process(delta: float) -> void:
	_show_tint(delta)
	if def == null:
		return
	# Up the stairs, dead and awake elsewhere, or moved by a command: all of it is leaving.
	if not _holds_player():
		close()
		return
	unrest.settle(delta)
	power.advance(delta)


# --- Going in and out


func is_open() -> bool:
	return def != null


func state_of(id: StringName) -> DenState:
	if not _states.has(id):
		_states[id] = DenState.new()
	return _states[id]


## Takes the player into a den, whose stairs are at `door`. Without a `way` that is where they
## arrive, otherwise at the inner end of that way.
func enter(den: DenDef, door: Vector2, way: StringName = &"", spot: String = "") -> void:
	open(den, door, spot)
	var at: Vector2 = door
	if way != &"":
		at = DenLayout.find(_location, &"den_way", "way", String(way)).global_position()
	_carry(at, BELOW)
	if not state_of(den.id).is_cleared:
		Events.ui.toast_requested.emit(den.name_key, {})
	DenEvents.bus().den_entered.emit(den.id)
	if way != &"" and den.kind_of(way) == DenDef.DROP:
		_land(den.way(way).get("soft", false) as bool)


## Takes the player out by another way than the stairs. A bar that was across it stays off.
func leave_by(way: StringName) -> void:
	var state: DenState = state_of(def.id)
	if def.kind_of(way) == DenDef.BARRED and not way in state.opened:
		state.opened.append(way)
		Events.ui.toast_requested.emit(&"dens.unbarred", {})
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var place: MapLocation = node as MapLocation
		if place.location_id == def.shell:
			var end: MapMarker = DenLayout.find(place, &"den_way", "way", String(way))
			_carry(end.global_position(), end.level)
			return
	# Opened by a command or in a sandbox, where nothing stands above.
	_carry(_door, Layers.Level.STREET)


## Down the hole of a `den_drop`.
func fall(line: String) -> void:
	var landing: MapMarker = DenLayout.find(_location, &"den_landing", "line", line)
	_carry(landing.global_position(), BELOW)
	_land(false)


## Builds the inside, so that its stairs are exactly below the way in. The seed decides where the
## heart lies, unless a test asks for one `spot`.
func open(den: DenDef, door: Vector2, spot: String = "") -> void:
	close()
	def = den
	_door = door
	unrest = DenUnrest.new()
	power = DenPower.new()
	var state: DenState = state_of(den.id)
	state.visit(den)
	power.is_steady = state.is_cleared
	_location = den.load_map().instantiate() as MapLocation
	if spot == "":
		spot = DenLayout.spot_in_run(den.id, _location)
	_location.parts = DenLayout.below(_location, spot)
	# The last location at a place is the one the player counts as being in.
	get_parent().get_parent().add_child(_location)
	_location.global_position = door - (Vector2(_stairs()) + Vector2.ONE * 0.5) * Units.PER_METRE
	_refresh_air()


## Takes the inside away again. Everybody in it is remembered where they are.
func close() -> void:
	if def == null:
		return
	var left: StringName = def.id
	var place: Rect2 = _location.bounds()
	for infected: Infected in _infected_in(place):
		var saveable: Saveable = infected.get_node("Saveable") as Saveable
		if infected.def_id == def.boss:
			# She feeds and heals while nobody is there.
			var health: HealthComponent = HealthComponent.of(infected)
			health.heal(health.max_health)
		if saveable.respawn_scene != "":
			# Born during the fight. It has no place to come back to.
			saveable.mark_destroyed()
		infected.queue_free()
	def = null
	_location.queue_free()
	_location = null
	_drop_air()
	DenEvents.bus().den_left.emit(left)


# --- The pack


## Everybody of the pack who still lives, whether they are loaded or not.
func pack_left() -> int:
	return _pack_markers().size() + _born().size()


## The whole pack comes to a place.
func wake(at: Vector2) -> void:
	unrest.value = DenUnrest.MAX
	unrest.is_awake = true
	for infected: Infected in _infected_in(_location.bounds()):
		if infected.state == Infected.State.DORMANT:
			infected.behaviour.hear(_alarm(at), 1.0)
	Services.audio.play_at(&"sfx.dens.wake", at, BELOW)
	DenEvents.bus().den_woke.emit(def.id, at)


## The heart is cut or the boss is dead. Those that still sleep die in their sleep.
func break_den() -> void:
	var state: DenState = state_of(def.id)
	if state.is_broken:
		return
	state.is_broken = true
	var loaded: Dictionary[StringName, Infected] = {}
	for infected: Infected in _infected_in(_location.bounds()):
		loaded[infected.save_id()] = infected
	# All are chosen before the first one dies: a bloater bursts, and that would wake its neighbors.
	var dying: Array[Infected] = []
	for marker: MapMarker in _pack_markers():
		var infected: Infected = loaded.get(marker.save_id)
		if infected == null:
			Services.save.mark_destroyed(marker.save_id)
		elif infected.state == Infected.State.DORMANT or def.boss != &"":
			dying.append(infected)
	for infected: Infected in dying:
		var info: DamageInfo = DamageInfo.create(infected.def.health * 100.0, DamageInfo.FALL)
		HealthComponent.of(infected).apply_damage(info)
	if def.boss != &"":
		for infected: Infected in _born():
			var info: DamageInfo = DamageInfo.create(infected.def.health * 100.0, DamageInfo.FALL)
			HealthComponent.of(infected).apply_damage(info)
	_check_cleared()


# --- Light


## Whether a lamp of the den shines on a place.
func is_lit(point: Vector2) -> bool:
	return lit_by(point) != &""


## The circuit whose light falls on a place, or empty.
func lit_by(point: Vector2) -> StringName:
	for node: Node in get_tree().get_nodes_in_group(DenLamp.GROUP):
		var lamp: DenLamp = node as DenLamp
		if lamp.shines_on(point):
			return lamp.circuit
	return &""


## Throws a breaker. The sudden light blinds whoever is awake in it, and wakes the sleepers.
func throw_breaker(circuit: StringName, at: Vector2) -> bool:
	if not power.throw(circuit):
		return false
	for infected: Infected in _infected_in(_location.bounds()):
		if lit_by(infected.global_position) != circuit or infected.def_id == def.boss:
			continue
		if infected.state == Infected.State.DORMANT:
			infected.behaviour.hear(_alarm(at), 1.0)
		else:
			CombatBody.of(infected).stagger(_tuning.number("breaker.daze_seconds"))
	if def.boss != &"" and not unrest.is_awake and not state_of(def.id).is_cleared:
		# Nobody lights up the lair of a boss unnoticed.
		wake(at)
	return true


# --- Saving


func save_state() -> Dictionary:
	var dens: Dictionary = {}
	for id: StringName in _states:
		dens[String(id)] = _states[id].save_state()
	return {
		"dens": dens,
		"inside": String(def.id) if def != null else "",
		"door": [_door.x, _door.y],
	}


func load_state(data: Dictionary) -> void:
	var was_open: bool = is_open()
	close()
	_states.clear()
	var dens: Dictionary = data["dens"]
	for id: String in dens:
		state_of(StringName(id)).load_state(dens[id] as Dictionary)
		if not (dens[id] as Dictionary).has("map"):
			# Saved before dens had more than one layout, when every map was named after its den.
			state_of(StringName(id)).map = "den_" + id.get_slice(".", 2)
	var inside: StringName = StringName(data["inside"] as String)
	if Content.registry(&"dens").has(inside):
		var door: Array = data["door"]
		var den: DenDef = Content.registry(&"dens").get_def(inside) as DenDef
		var is_rebuilt: bool = state_of(inside).map != den.map
		# The scene is still being put together when this is called.
		_reopen.call_deferred(
			inside, Vector2(door[0] as float, door[1] as float), was_open, is_rebuilt
		)


func _reopen(id: StringName, door: Vector2, after_another: bool, is_rebuilt: bool) -> void:
	if after_another:
		# The old pack has to be gone, or the new one takes itself for already there.
		await get_tree().process_frame
	open(Content.registry(&"dens").get_def(id) as DenDef, door)
	var player: Node2D = _player()
	if player != null:
		if is_rebuilt:
			# There may be a wall now where they stood.
			player.global_position = door
		WorldStreamer.current(get_tree()).load_now(player.global_position)
		player.get_parent().move_child(player, -1)


# --- Inside


func _holds_player() -> bool:
	var player: Node2D = _player()
	# Between two worlds there may be nobody for a moment.
	if player == null:
		return true
	return (
		LevelBody.level_of(player) == BELOW and _location.bounds().has_point(player.global_position)
	)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


## Puts the player somewhere at once, behind a moment of darkness.
func _carry(at: Vector2, level: Layers.Level) -> void:
	# The place comes first, or its stairs would be drawn over whoever stands on them.
	WorldStreamer.current(get_tree()).load_now(at)
	var player: Node2D = _player()
	player.global_position = at
	WorldRoot.current(get_tree()).change_level(player, level)
	_fade.color.a = 1.0
	Services.audio.play_at(&"sfx.dens.enter", at, level)


func _land(is_soft: bool) -> void:
	var noise: NoiseEmitter = NoiseEmitter.of(_player())
	noise.emit_noise(&"noise.dens.soft_landing" if is_soft else &"noise.dens.landing")


## The cell of the stairs that lead out.
func _stairs() -> Vector2i:
	for marker: MapMarker in _location.markers(&"link"):
		if marker.text("to") == "street":
			return marker.cell
	push_error("%s has no way out" % def.id)
	return Vector2i.ZERO


func _infected_in(place: Rect2) -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.is_queued_for_deletion():
			continue
		if LevelBody.level_of(infected) == BELOW and place.has_point(infected.global_position):
			result.append(infected)
	return result


## The places of those that have not died yet.
func _pack_markers() -> Array[MapMarker]:
	return _location.markers(&"spawn").filter(
		func(marker: MapMarker) -> bool:
			return marker.props.has("enemy") and not Services.save.is_destroyed(marker.save_id)
	)


## Those that came into the world during play.
func _born() -> Array[Infected]:
	return _infected_in(_location.bounds()).filter(
		func(infected: Infected) -> bool:
			return (infected.get_node("Saveable") as Saveable).respawn_scene != ""
	)


func _check_cleared() -> void:
	var state: DenState = state_of(def.id)
	if not state.is_broken or state.is_cleared or pack_left() > 0:
		return
	state.is_cleared = true
	power.is_steady = true
	_refresh_air()
	Services.audio.play_ui(&"sfx.dens.cleared")
	Events.ui.toast_requested.emit(&"dens.cleared", {})
	if def.unlocks_hideout != &"":
		Events.ui.toast_requested.emit(&"dens.hideout_open", {})
	DenEvents.bus().den_cleared.emit(def.id)


func _alarm(at: Vector2) -> NoiseEvent:
	var noise: NoiseEvent = NoiseEvent.new()
	noise.position = at
	noise.level = BELOW
	noise.radius_m = Units.to_metres(_location.bounds().size.length())
	return noise


func _refresh_air() -> void:
	_drop_air()
	if def.air_points_per_second <= 0.0 or state_of(def.id).is_cleared:
		return
	_air = ViralAir.new()
	_air.points_per_second = def.air_points_per_second
	_air.size_m = Vector2(_location.size_cells)
	_air.level = BELOW
	_location.add_child(_air)
	_air.global_position = _location.bounds().get_center()


func _drop_air() -> void:
	if is_instance_valid(_air):
		_air.queue_free()
	_air = null


func _on_noise(noise: NoiseEvent) -> void:
	if def == null or noise.team == Groups.INFECTED or noise.level != BELOW:
		return
	if state_of(def.id).is_cleared or not _location.bounds().has_point(noise.position):
		return
	if unrest.add_noise(noise.radius_m):
		wake(noise.position)


func _on_died(entity: Node, _info: DamageInfo) -> void:
	if def == null or not entity is Infected:
		return
	if def.boss != &"" and (entity as Infected).def_id == def.boss:
		break_den.call_deferred()
	# The save learns of the death right after this event.
	_check_after_death.call_deferred()


func _check_after_death() -> void:
	if def != null:
		_check_cleared()


## A hideout above or beside a den stays closed until the den is quiet.
func _on_chunk_loaded(chunk: MapChunk) -> void:
	if chunk.location == _location:
		DenTissue.dress(chunk)
	for den: DenDef in Content.registry(&"dens").all():
		if den.unlocks_hideout != &"" and den.unlocks_hideout == chunk.location.location_id:
			for node: Node in chunk.get_children():
				if node is Hideout:
					(node as Hideout).claim_rules.append(_claim_problem.bind(den.id))


func _claim_problem(den_id: StringName) -> StringName:
	return &"" if state_of(den_id).is_cleared else &"dens.hideout_shut"


# --- The look


func _show_tint(delta: float) -> void:
	var wanted: float = 0.0
	if def != null and not state_of(def.id).is_cleared:
		wanted = _tuning.number("look.tint")
	_fade.color.a = move_toward(_fade.color.a, 0.0, delta / _tuning.number("look.fade_seconds"))
	_fade.visible = _fade.color.a > 0.0
	if is_equal_approx(_tint, wanted):
		return
	_tint = move_toward(_tint, wanted, delta)
	var stack: PostStack = PostStack.current(get_tree())
	if stack != null:
		stack.set_tint(TINT, _tint)


func _add_fade() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.visible = false
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	add_child(layer)
