class_name MapDoor
extends MapThing
## A door. Opens, closes, can be locked, and gives way when its health runs out.

var is_open: bool = false
var is_locked: bool = false
var is_broken: bool = false

@onready var _shape: CollisionShape2D = $Shape
@onready var _shadow: LightOccluder2D = $Shadow
@onready var _way: NavigationRegion2D = $Way
@onready var _health: HealthComponent = $Health
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/Shape
@onready var _noise: NoiseEmitter = $NoiseEmitter


func map_setup(from: MapMarker) -> void:
	super(from)
	is_locked = from.text("lock") != ""


func _ready() -> void:
	_health.max_health = tuning().number("door.health")
	_health.died.connect(func(_info: DamageInfo) -> void: break_down())
	_health.modifiers.append(_hold_against_hands)
	if marker != null and marker.text("axis") == "y":
		for part: Node2D in [_shape, _shadow, $Hurtbox as Node2D]:
			part.rotation = PI / 2.0
	_add_way()
	super()


## Lets the actor open or close the door. Returns false when it stays as it was.
func use(actor: Node) -> bool:
	if is_broken:
		return false
	if is_open:
		return close()
	if is_locked:
		world_events().unlock_requested.emit(self, actor)
	if is_locked:
		Events.ui.toast_requested.emit(&"world.door.is_locked", {})
		return false
	return open()


func open() -> bool:
	if is_open or is_locked or is_broken:
		return false
	_set_open(true)
	return true


## Refuses while somebody stands in the doorway.
func close() -> bool:
	if not is_open or is_broken:
		return false
	if _is_occupied():
		Events.ui.toast_requested.emit(&"world.door.blocked", {})
		return false
	_set_open(false)
	return true


func unlock() -> void:
	is_locked = false
	_refresh()


## Only a closed door can be locked.
func lock() -> void:
	is_locked = not is_open and not is_broken
	_refresh()


func break_down() -> void:
	if is_broken:
		return
	is_broken = true
	is_locked = false
	_noise.emit_noise(&"noise.world.door_break")
	_refresh()
	world_events().door_broken.emit(self)
	if not is_open:
		is_open = true
		Events.world.door_changed.emit(self, true)


func save_state() -> Dictionary:
	return {
		"open": is_open, "locked": is_locked, "broken": is_broken, "health": _health.save_state()
	}


func load_state(state: Dictionary) -> void:
	is_open = state["open"] as bool
	is_locked = state["locked"] as bool
	is_broken = state["broken"] as bool
	_health.load_state(state["health"] as Dictionary)
	_refresh()


## Bare hands take long to get through wood. Heavy blows, tools and acid do not.
func _hold_against_hands(info: DamageInfo) -> void:
	var is_bare: bool = info.type in [DamageInfo.BLUNT, DamageInfo.SLASH, DamageInfo.BITE]
	if (
		is_bare
		and info.team == Groups.INFECTED
		and info.amount < tuning().number("door.heavy_blow")
	):
		info.amount *= tuning().number("door.claw_share")


func _set_open(value: bool) -> void:
	is_open = value
	_noise.emit_noise(&"noise.world.door")
	_refresh()
	Events.world.door_changed.emit(self, is_open)


func _on_interacted(actor: Node) -> void:
	use(actor)


func _refresh() -> void:
	if not is_node_ready():
		return
	var is_shut: bool = not is_open and not is_broken
	_shape.set_deferred("disabled", not is_shut)
	_hurt_shape.set_deferred("disabled", is_broken)
	_shadow.visible = is_shut
	interactable.enabled = not is_broken
	interactable.blocks_way = is_shut
	if is_locked:
		interactable.prompt_key = &"world.door.locked"
	else:
		interactable.prompt_key = &"world.door.close" if is_open else &"world.door.open"
	show_sprite(&"sprite.world.door_broken" if is_broken else &"sprite.world.door")
	# The hinge is at the left end of the closed door, or at the top end in an upright wall.
	var along: float = PI / 2.0 if marker != null and marker.text("axis") == "y" else 0.0
	visual.position = Vector2(-Units.PER_METRE / 2.0, 0.0).rotated(along)
	visual.rotation = along - (PI / 2.0 if is_open and not is_broken else 0.0)
	var cost: String = "path_cost_locked_m" if is_locked else "path_cost_closed_m"
	_way.enter_cost = Units.m(tuning().number("door." + cost)) if is_shut else 0.0


func _apply_level(level: Layers.Level) -> void:
	_shadow.occluder_light_mask = Layers.light_bit(level)
	_way.navigation_layers = Layers.nav_bit(Layers.NavKind.WALK, level)


## Paths lead through closed doors at a price, so characters come up to them and decide.
func _add_way() -> void:
	if marker == null or marker.way.is_empty():
		return
	var area: NavigationPolygon = NavigationPolygon.new()
	area.vertices = marker.way
	area.add_polygon(PackedInt32Array(range(marker.way.size())))
	_way.position = -Vector2.ONE * Units.PER_METRE / 2.0
	_way.navigation_polygon = area


func _is_occupied() -> bool:
	var level: Layers.Level = LevelBody.level_of(self)
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _shape.shape
	query.transform = _shape.global_transform
	query.collision_mask = Layers.mask([Layers.Category.PLAYER, Layers.Category.NPC], level)
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
