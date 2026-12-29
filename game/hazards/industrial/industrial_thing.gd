class_name IndustrialThing
extends Node2D
## Base of the machines a map places. Knows its marker and the plant of its location, and finds
## whoever stands near.

const FLAT_Z: int = -12
const OVERHEAD_Z: int = 44
const MOST_VICTIMS: int = 48
const REACH: float = 24.0
## Tells a modifier what hit it, `meta.industrial`, for a boss with thick plates.
const META: StringName = &"industrial"

var marker: MapMarker = null
var plant: IndustrialPlant = null

var _sprite: Sprite2D = null
var _tuning: TuningTable = Content.tuning(&"industrial")


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())


func map_setup(from: MapMarker) -> void:
	marker = from


func _enter_tree() -> void:
	plant = IndustrialSystem.current(get_tree()).plant_of(marker.location)


func level() -> Layers.Level:
	return LevelBody.level_of(self)


func show_sprite(id: StringName, z: int = 0) -> Sprite2D:
	if _sprite != null:
		_sprite.queue_free()
	_sprite = Assets.sprite(id)
	_sprite.z_index = z
	_sprite.light_mask = Layers.light_bit(level())
	add_child(_sprite)
	move_child(_sprite, 0)
	return _sprite


func add_interactable(prompt: StringName, hold: float) -> Interactable:
	var interactable: Interactable = Interactable.new()
	interactable.prompt_key = prompt
	interactable.hold_seconds = hold
	interactable.rank = 1
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = REACH
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	interactable.add_child(shape)
	add_child(interactable)
	return interactable


## One hurtbox of everybody a shape touches. With `behind_walls` off, walls protect.
func boxes_in(shape: Shape2D, middle: Vector2, behind_walls: bool) -> Array[Hurtbox]:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, middle)
	query.collision_mask = Layers.bit(Layers.Category.HURTBOX, level())
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Dictionary[Node, Hurtbox] = {}
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for overlap: Dictionary in space.intersect_shape(query, MOST_VICTIMS):
		var box: Hurtbox = overlap["collider"] as Hurtbox
		if box != null and (behind_walls or not is_walled_off(middle, box)):
			found[Components.entity_of(box)] = box
	return found.values()


func is_walled_off(from: Vector2, target: Node2D) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, target.global_position, Layers.bit(Layers.Category.SOLID, level())
	)
	var wall: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if wall.is_empty():
		return false
	# A door is a wall itself.
	return Components.entity_of(wall["collider"] as Node) != Components.entity_of(target)


## Hurts everybody around a place, less towards the edge. `group` names a table in the tuning.
func burst(middle: Vector2, group: String, type: StringName, strength: float) -> void:
	var reach: float = Units.m(_tuning.number(group + ".radius_m"))
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = reach
	for box: Hurtbox in boxes_in(circle, middle, false):
		var far: float = clampf(middle.distance_to(box.global_position) / reach, 0.0, 1.0)
		var share: float = strength * lerpf(1.0, _tuning.number(group + ".edge_share"), far)
		var info: DamageInfo = DamageInfo.create(
			_tuning.number(group + ".damage") * share * _factor(box, group), type
		)
		info.stagger = _tuning.number(group + ".stagger") * share
		info.knockback = _tuning.number(group + ".knockback_m") * share
		info.direction = middle.direction_to(box.global_position)
		hit(box, info, StringName(group))


func hit(box: Hurtbox, info: DamageInfo, what: StringName) -> void:
	info.level = level()
	info.position = box.global_position
	info.meta[META] = what
	box.receive(info)


## Machines are heavier on the infected, so that luring them in pays off.
func _factor(box: Hurtbox, group: String) -> float:
	var is_infected: bool = Components.entity_of(box).is_in_group(Groups.INFECTED)
	return _tuning.number(group + ".infected_factor") if is_infected else 1.0
