class_name IndustrialShutter
extends IndustrialThing
## A `power_shutter circuit=<name>` marker in a gap of a wall: a steel shutter that rolls up while
## its circuit is fed, and comes down again without it. Never the only way to something needed.

const SIZE: Vector2 = Vector2(32.0, 32.0)
const PADDING: float = 14.0

var circuit: StringName = &""
var is_up: bool = false

var _body: StaticBody2D = StaticBody2D.new()
var _shape: CollisionShape2D = CollisionShape2D.new()
var _occluder: LightOccluder2D = LightOccluder2D.new()


func _init() -> void:
	super()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = SIZE
	_shape.shape = box
	_body.add_child(_shape)
	add_child(_body)
	var half: Vector2 = SIZE / 2.0
	_occluder.occluder = OccluderPolygon2D.new()
	_occluder.occluder.polygon = [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]
	_occluder.occluder.cull_mode = OccluderPolygon2D.CULL_COUNTER_CLOCKWISE
	add_child(_occluder)


func map_setup(from: MapMarker) -> void:
	super(from)
	circuit = StringName(from.text("circuit"))


func _ready() -> void:
	_body.collision_layer = Layers.bit(Layers.Category.SOLID, level())
	_body.collision_mask = 0
	_occluder.occluder_light_mask = Layers.light_bit(level())
	show_sprite(&"sprite.stacks.shutter")
	_set_up(plant.is_live(circuit))


func _physics_process(_delta: float) -> void:
	var wants_up: bool = plant.is_live(circuit)
	if wants_up == is_up or (not wants_up and _is_occupied()):
		return
	_set_up(wants_up)
	Services.audio.play_at(&"sfx.industrial.shutter", global_position, level())


func _set_up(value: bool) -> void:
	is_up = value
	_shape.set_deferred(&"disabled", is_up)
	_occluder.visible = not is_up
	_sprite.modulate.a = 0.25 if is_up else 1.0


## It waits for whoever stands below it.
func _is_occupied() -> bool:
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = SIZE + Vector2.ONE * PADDING
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = Layers.mask([Layers.Category.PLAYER, Layers.Category.NPC], level())
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
