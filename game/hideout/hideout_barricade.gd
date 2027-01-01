class_name HideoutBarricade
extends StaticBody2D
## The place for boards across a door or window of a hideout. While they stand, nothing passes
## and the door behind them takes no harm. Boards are built, repaired and taken down by hand.

const GROUP: StringName = &"hideout_barricade"
const SCENE: String = "res://game/hideout/hideout_barricade.tscn"
const MATERIAL_ITEM: StringName = &"item.wood"
## The space a person takes, and how far from the wall they stand, to find the free side of a door.
const ELBOW_ROOM: float = 10.0
const STANDING_OFF: float = 28.0

## The MapDoor or MapWindow behind it.
var host: MapThing = null
var hideout_id: StringName = &""
var is_built: bool = false

var _boards: BoardsLook = BoardsLook.new()

## Whether whoever stands here can pay for a repair.
var _has_wood: bool = false
var _has_side: bool = false

## The building it belongs to.
var _area: HideoutArea = null
var _tuning: TuningTable = Content.tuning(&"hideout")

@onready var _shape: CollisionShape2D = $Shape
@onready var _shadow: LightOccluder2D = $Shadow
@onready var _visual: Node2D = $Visual
@onready var _health: HealthComponent = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _interactable: Interactable = $Interactable
@onready var _noise: NoiseEmitter = $NoiseEmitter


static func create(thing: MapThing, area: HideoutArea) -> HideoutBarricade:
	var place: HideoutBarricade = (load(SCENE) as PackedScene).instantiate() as HideoutBarricade
	place.host = thing
	place.hideout_id = area.id
	place._area = area
	place.position = thing.position
	place.rotation = PI / 2.0 if area.is_upright(thing.marker) else 0.0
	(place.get_node("LevelBody") as LevelBody).level = area.level
	var saveable: Saveable = place.get_node("Saveable") as Saveable
	saveable.save_id = StringName(String(thing.marker.save_id) + ".barricade")
	return place


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_health.max_health = _tuning.number("barricade.health")
	_health.modifiers.append(_soften)
	_health.damaged.connect(func(_info: DamageInfo) -> void: _refresh())
	_health.died.connect(_on_broken)
	_interactable.condition = _can_be_worked_on
	_interactable.interacted.connect(work)
	LevelBody.follow(self, _apply_level)
	if host != null:
		host.interactable.condition = _host_can_be_used
		HealthComponent.of(host).modifiers.append(_shield_host)
	_refresh()


func _exit_tree() -> void:
	if is_instance_valid(host):
		host.interactable.condition = Callable()
		HealthComponent.of(host).modifiers.erase(_shield_host)


## A door that anyone could walk through.
func is_way_in() -> bool:
	var door: MapDoor = host as MapDoor
	return door != null and door.is_open and not is_built


## Does what is most useful now: build, repair, or take down.
func work(actor: Node) -> void:
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	if inventory == null:
		return
	if not is_built:
		_build(inventory)
	elif _wants_repair():
		_repair(inventory)
	else:
		is_built = false
		inventory.pick_up(ItemStack.create(MATERIAL_ITEM, _tuning.integer("barricade.returned")))
		_knock()
	_refresh()


func save_state() -> Dictionary:
	return {"built": is_built, "health": _health.health}


func load_state(state: Dictionary) -> void:
	is_built = state["built"] as bool
	_health.health = state["health"] as float
	_refresh(false)


func _build(inventory: InventoryComponent) -> void:
	if _is_occupied():
		Events.ui.toast_requested.emit(&"hideout.barricade.blocked", {})
	elif _pay(inventory, _tuning.integer("barricade.cost")):
		is_built = true
		_health.revive(_health.max_health)
		_knock()


func _repair(inventory: InventoryComponent) -> void:
	if _pay(inventory, _tuning.integer("barricade.repair_cost")):
		_health.heal(_tuning.number("barricade.repair_health"))
		_knock()


func _pay(inventory: InventoryComponent, count: int) -> bool:
	if inventory.spend(MATERIAL_ITEM, count):
		return true
	Events.ui.toast_requested.emit(&"hideout.barricade.no_wood", {"count": count})
	return false


## Without wood they can only come down, or worn boards would lock the player in.
func _wants_repair() -> bool:
	return (
		_has_wood and _health.health < _health.max_health * _tuning.number("barricade.repair_below")
	)


## Hammering is heard.
func _knock() -> void:
	_noise.emit_noise(&"noise.hideout.hammer")
	Services.audio.play_at(&"sfx.hideout.hammer", global_position, LevelBody.level_of(self))


## Boards hold much longer against hands than against tools, fire and acid.
func _soften(info: DamageInfo) -> void:
	var shares: Dictionary = _tuning.table("barricade.damage_share")
	info.amount *= shares.get(String(info.type), shares["other"]) as float
	Services.audio.play_at(&"sfx.hideout.board_hit", global_position, LevelBody.level_of(self))


func _shield_host(info: DamageInfo) -> void:
	if is_built:
		info.amount = 0.0


func _host_can_be_used(_actor: Node) -> bool:
	return not is_built


## An open door has to be shut first. A broken one leaves a hole that boards can close.
## New boards go up from the inside only. From outside, whoever stands at a door wants in.
func _can_be_worked_on(actor: Node) -> bool:
	_note_wood(actor)
	if is_built:
		return true
	if _area != null and not _area.world_rect().has_point((actor as Node2D).global_position):
		return false
	_choose_side()
	var door: MapDoor = host as MapDoor
	return door == null or not door.is_open or door.is_broken


## The boards are worked on from beside the middle of the door, because the middle opens it. If
## a wall or furniture stands on that side, nobody could get there, so it is the other one.
func _choose_side() -> void:
	if _has_side or _area == null:
		return
	_has_side = true
	if _is_side_blocked(1.0) and not _is_side_blocked(-1.0):
		_interactable.position.x = -_interactable.position.x


func _is_side_blocked(side: float) -> bool:
	var inside: Rect2 = _area.world_rect()
	var inwards: Vector2 = global_position.direction_to(
		global_position.clamp(inside.position, inside.end)
	)
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = ELBOW_ROOM
	var handle: Vector2 = to_global(Vector2(absf(_interactable.position.x) * side, 0.0))
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, handle + inwards * STANDING_OFF)
	query.collision_mask = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW], LevelBody.level_of(self)
	)
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _note_wood(actor: Node) -> void:
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	var cost: int = _tuning.integer("barricade.repair_cost")
	var has_wood: bool = inventory != null and inventory.count_of(MATERIAL_ITEM) >= cost
	if has_wood != _has_wood:
		_has_wood = has_wood
		_refresh()


func _on_broken(_info: DamageInfo) -> void:
	is_built = false
	_noise.emit_noise(&"noise.world.door_break")
	var level: Layers.Level = LevelBody.level_of(self)
	Events.fx.effect_requested.emit(&"fx.debris", global_position, level, {})
	Events.ui.toast_requested.emit(&"hideout.barricade.broken", {})
	_refresh()


func _refresh(animate: bool = true) -> void:
	if not is_node_ready():
		return
	_shape.set_deferred(&"disabled", not is_built)
	_hurtbox.enabled = is_built
	_shadow.visible = is_built
	_boards.pose(_visual, is_built, _health.health / _health.max_health, animate)
	var wear: float = 1.0 - _health.health / _health.max_health
	_visual.modulate = Color.WHITE.lerp(Color(0.5, 0.42, 0.38), wear)
	var task: String = "build"
	if is_built:
		task = "repair" if _wants_repair() else "remove"
	_interactable.hold_seconds = _tuning.number("barricade.%s_seconds" % task)
	if task == "build" and host is MapWindow:
		task = "build_window"
	_interactable.prompt_key = StringName("hideout.barricade." + task)
	_interactable.blocks_way = is_built and host is MapDoor


func _apply_level(level: Layers.Level) -> void:
	_shadow.occluder_light_mask = Layers.light_bit(level)
	_visual.light_mask = Layers.light_bit(level)


func _is_occupied() -> bool:
	var level: Layers.Level = LevelBody.level_of(self)
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = _shape.shape
	query.transform = _shape.global_transform
	query.collision_mask = Layers.mask([Layers.Category.PLAYER, Layers.Category.NPC], level)
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
