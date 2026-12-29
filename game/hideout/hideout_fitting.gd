class_name HideoutFitting
extends Node2D
## Base of what the player sets up in and around a hideout. It is made from an item, belongs
## to the hideout it stands at, and can be taken down again.

const GROUP: StringName = &"hideout_fitting"
const KIND: StringName = &"hideout"

@export var def_id: StringName = &""

var def: HideoutFittingDef = null
var hideout_id: StringName = &""

@onready var _visual: Node2D = $Visual
@onready var _saveable: Saveable = $Saveable
@onready var _interactable: Interactable = $Interactable


## Puts one into the world. Check `problem_at` first.
static func place(
	world: WorldRoot, id: StringName, at: Vector2, level: Layers.Level
) -> HideoutFitting:
	var placed: HideoutFittingDef = Content.registry(KIND).get_def(id) as HideoutFittingDef
	var fitting: HideoutFitting = (
		(load(placed.scene) as PackedScene).instantiate() as HideoutFitting
	)
	fitting.def_id = id
	var owner_state: HideoutState = HideoutSystem.current(world.get_tree()).home_at(
		at, level, _yard_m()
	)
	fitting.hideout_id = owner_state.id if owner_state != null else &""
	var saveable: Saveable = fitting.get_node("Saveable") as Saveable
	saveable.save_id = Saveable.make_id(String(id).get_slice(".", 1))
	saveable.respawn_scene = placed.scene
	world.spawn(fitting, at, level)
	return fitting


## Why nothing can be set up at this place, as a text key, or empty.
static func problem_at(near: Node2D, at: Vector2, level: Layers.Level) -> StringName:
	var tree: SceneTree = near.get_tree()
	if HideoutSystem.current(tree).home_at(at, level, _yard_m()) == null:
		return &"hideout.place.not_home"
	var tuning: TuningTable = Content.tuning(&"hideout")
	for node: Node in tree.get_nodes_in_group(GROUP):
		var other: Node2D = node as Node2D
		if LevelBody.level_of(other) == level:
			if other.global_position.distance_to(at) < Units.m(tuning.number("place.apart_m")):
				return &"hideout.place.no_room"
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(tuning.number("place.clear_m"))
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, at)
	query.collision_mask = Layers.mask(
		[Layers.Category.SOLID, Layers.Category.LOW, Layers.Category.GAP], level
	)
	var space: PhysicsDirectSpaceState2D = near.get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return &"hideout.place.no_room"
	# Not through a wall either.
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		near.global_position, at, query.collision_mask
	)
	return &"" if space.intersect_ray(ray).is_empty() else &"hideout.place.no_room"


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_apply_def()
	_interactable.interacted.connect(_on_interacted)


## The state of the hideout it belongs to.
func home() -> HideoutState:
	return HideoutSystem.current(get_tree()).state_of(hideout_id)


## The name of its load on the generator.
func load_id() -> StringName:
	return _saveable.save_id


## Returns the item to whoever takes it down.
func take_down(actor: Node) -> void:
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	if inventory == null or inventory.pick_up(ItemStack.create(def.item)) > 0:
		return
	home().power.disconnect_load(load_id())
	_saveable.mark_destroyed()
	queue_free()


## Whether the infected could still break something about it.
func can_be_wrecked() -> bool:
	return false


func wreck() -> void:
	pass


func save_state() -> Dictionary:
	return {"def": String(def_id), "hideout": String(hideout_id)}


func load_state(state: Dictionary) -> void:
	def_id = StringName(state["def"] as String)
	hideout_id = StringName(state["hideout"] as String)
	_apply_def()


func _apply_def() -> void:
	def = Content.registry(KIND).get_def(def_id) as HideoutFittingDef
	_show(def.sprite)


func _on_interacted(actor: Node) -> void:
	take_down(actor)


func _show(sprite: StringName) -> void:
	for old: Node in _visual.get_children():
		old.free()
	var picture: Sprite2D = Assets.sprite(sprite)
	picture.light_mask = Layers.light_bit(LevelBody.level_of(self))
	_visual.add_child(picture)


static func _yard_m() -> float:
	return Content.tuning(&"hideout").number("home_margin_m")
