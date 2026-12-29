class_name IndustrialLiveFloor
extends IndustrialThing
## A `live_floor circuit=<name> size=<width>x<height>` marker: standing water with a cable in it,
## from this cell to the right and down. It shocks whoever steps in while the circuit is fed.

const SPARK_SECONDS: float = 0.35
const WATER: Color = Color(0.16, 0.21, 0.23, 0.62)
const SHINE: Color = Color(0.62, 0.8, 0.9, 0.55)

var circuit: StringName = &""
## In world units.
var size: Vector2 = Vector2.ZERO

var _until_shock: float = 0.0
var _until_spark: float = 0.0
var _was_live: bool = false


func map_setup(from: MapMarker) -> void:
	super(from)
	circuit = StringName(from.text("circuit"))
	var sides: PackedStringArray = from.text("size", "2x2").split("x")
	size = Vector2(sides[0].to_float(), sides[1].to_float()) * Units.PER_METRE


func _ready() -> void:
	# Under the feet of everybody.
	var pool: Node2D = Node2D.new()
	pool.z_index = FLAT_Z
	pool.light_mask = Layers.light_bit(level())
	pool.draw.connect(_draw_pool.bind(pool))
	add_child(pool)


func _physics_process(delta: float) -> void:
	var is_live: bool = plant.is_live(circuit)
	if is_live != _was_live:
		_was_live = is_live
		(get_child(-1) as Node2D).queue_redraw()
	if not is_live:
		return
	_until_shock -= delta
	_until_spark -= delta
	if _until_spark <= 0.0:
		_until_spark = SPARK_SECONDS
		# Looks only, so it does not touch the seeded streams.
		var at: Vector2 = Vector2(randf(), randf()) * size
		Events.fx.effect_requested.emit(&"fx.industrial.arc", _corner() + at, level(), {})
	if _until_shock <= 0.0:
		_until_shock = _tuning.number("shock.every_seconds")
		_shock()


## Whether a place is in the water.
func covers(point: Vector2) -> bool:
	return Rect2(_corner(), size).has_point(point)


func _shock() -> void:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	for box: Hurtbox in boxes_in(shape, _corner() + size / 2.0, true):
		# Who only leans over the edge keeps dry feet.
		if not covers((Components.entity_of(box) as Node2D).global_position):
			continue
		var info: DamageInfo = DamageInfo.create(
			_tuning.number("shock.damage") * _factor(box, "shock"), DamageInfo.SHOCK
		)
		info.stagger = _tuning.number("shock.stagger")
		hit(box, info, &"shock")


## The marker stands in the middle of the first cell.
func _corner() -> Vector2:
	return global_position - Vector2.ONE * Units.PER_METRE / 2.0


func _draw_pool(pool: Node2D) -> void:
	var half: float = Units.PER_METRE / 2.0
	var outline: PackedVector2Array = []
	var middle: Vector2 = size / 2.0 - Vector2.ONE * half
	for step: int in 40:
		var angle: float = TAU * step / 40.0
		# Between a circle and a box, with an uneven edge.
		var way: Vector2 = Vector2.from_angle(angle)
		var stretch: float = 1.0 / maxf(absf(way.x), absf(way.y))
		var reach: float = lerpf(1.0, stretch, 0.7) * (0.95 + 0.05 * sin(angle * 7.0))
		outline.append(middle + way * minf(reach, stretch) * size / 2.0)
	pool.draw_colored_polygon(outline, WATER)
	if _was_live:
		outline.append(outline[0])
		pool.draw_polyline(outline, SHINE, 1.5)
