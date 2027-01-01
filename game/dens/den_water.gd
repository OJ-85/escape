class_name DenWater
extends DenPart
## A `den_water size=<width>x<height>` marker: standing water on every cell of that area whose
## ground is the tunnel tile. Wading is slow, and loud unless it is done with care. A DenPump
## runs it off.

const GROUND: String = "tile.world.tunnel"
const DEEP: Color = Color(0.1, 0.16, 0.16, 0.78)
const SHINE: Color = Color(0.55, 0.68, 0.66, 0.2)

var _cells: Dictionary[Vector2i, bool] = {}
var _shapes: Array[PackedVector2Array] = []
var _pool: Node2D = Node2D.new()
var _player: PlayerController = null
var _last: Vector2 = Vector2.INF
var _waded: float = 0.0
var _depth: float = 1.0
var _flow := ShaderMaterial.new()
var _elapsed := 0.0
var _last_step := -1.0


func map_setup(from: MapMarker) -> void:
	super(from)
	var area: Rect2i = Rect2i(marker.cell, size_of(marker))
	for part: MapPart in marker.location.parts:
		if part.level == marker.level:
			_read(part, area)
	_shapes = _outlines()


func _ready() -> void:
	_pool.z_index = Layers.z_for(level()) - 14
	_pool.z_as_relative = false
	_pool.light_mask = Layers.light_bit(level())
	_flow.shader = preload("res://game/fx/weather/pool.gdshader")
	_flow.set_shader_parameter(&"noise", Assets.texture(WeatherLayer.NOISE))
	_flow.set_shader_parameter(&"per_metre", Units.PER_METRE)
	_pool.material = _flow
	_pool.draw.connect(_draw_pool)
	add_child(_pool)
	_depth = 0.0 if _is_drained() else 1.0


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.speed_modifiers.erase(_drag)


func _physics_process(delta: float) -> void:
	if _is_drained():
		_depth = move_toward(_depth, 0.0, delta / number("water.drain_seconds"))
	_pool.modulate.a = _depth
	_pool.visible = _depth > 0.0
	if _pool.visible:
		_elapsed += delta
		_flow.set_shader_parameter(&"seconds", _elapsed)
		_flow.set_shader_parameter(&"age", _elapsed - _last_step)
	_follow_player()
	if _player == null or not covers(_player.global_position):
		_last = Vector2.INF
		return
	var at: Vector2 = _player.global_position
	if _last != Vector2.INF:
		_waded += _last.distance_to(at)
	_last = at
	if _waded >= Units.m(number("water.step_m")):
		_waded = 0.0
		_splash()


## Whether somebody at a point of the world stands in water.
func covers(point: Vector2) -> bool:
	# Counted from this node, because the location may be gone for the last frame.
	var away: Vector2 = (point - global_position) / Units.PER_METRE + Vector2.ONE * 0.5
	return _depth > 0.5 and _cells.has(marker.cell + Vector2i(away.floor()))


## Whoever goes slowly makes no waves.
func _splash() -> void:
	_last_step = _elapsed
	_flow.set_shader_parameter(&"foot", _player.global_position / Units.PER_METRE)
	var speed: float = Units.to_metres(_player.velocity.length())
	var noise: NoiseEmitter = NoiseEmitter.of(_player)
	var before: float = noise.radius_scale
	noise.radius_scale = before * minf(speed / number("water.loud_at_mps"), 1.0)
	noise.emit_noise(&"noise.dens.wade")
	noise.radius_scale = before


func _follow_player() -> void:
	if is_instance_valid(_player):
		return
	_player = get_tree().get_first_node_in_group(Groups.PLAYER) as PlayerController
	if _player != null:
		_player.speed_modifiers.append(_drag)


func _drag() -> float:
	return number("water.speed") if _last != Vector2.INF else 1.0


func _is_drained() -> bool:
	var system: DenSystem = den()
	return system != null and system.is_open() and system.state_of(system.def.id).is_drained


func _read(part: MapPart, area: Rect2i) -> void:
	for y: int in part.ground.size():
		for x: int in part.ground[y].length():
			var code: int = part.ground[y].unicode_at(x)
			var cell: Vector2i = part.chunk * MapPart.CELLS + Vector2i(x, y)
			if code != MapPart.NO_TILE and area.has_point(cell):
				if part.palette[code - MapPart.FIRST_TILE] == GROUND:
					_cells[cell] = true


## The banks, with round corners, relative to this.
func _outlines() -> Array[PackedVector2Array]:
	var merged: Array[PackedVector2Array] = []
	var rows: Dictionary[Vector2i, int] = {}
	for cell: Vector2i in _cells:
		if not _cells.has(cell + Vector2i.LEFT):
			var length: int = 1
			while _cells.has(cell + Vector2i(length, 0)):
				length += 1
			rows[cell] = length
	for cell: Vector2i in rows:
		var from: Vector2 = (Vector2(cell - marker.cell) - Vector2.ONE * 0.5) * Units.PER_METRE
		var size: Vector2 = Vector2(rows[cell], 1.0) * Units.PER_METRE + Vector2(0.0, 0.5)
		var row: PackedVector2Array = [
			from, from + Vector2(size.x, 0.0), from + size, from + Vector2(0.0, size.y)
		]
		var rest: Array[PackedVector2Array] = []
		for other: PackedVector2Array in merged:
			var both: Array[PackedVector2Array] = Geometry2D.merge_polygons(row, other)
			if both.size() == 1:
				row = both[0]
			else:
				rest.append(other)
		rest.append(row)
		merged = rest
	var smooth: Array[PackedVector2Array] = []
	for shape: PackedVector2Array in merged:
		for core: PackedVector2Array in _grown(shape, -13.0):
			smooth.append_array(_grown(core, 15.0))
	return smooth


static func _grown(shape: PackedVector2Array, by: float) -> Array[PackedVector2Array]:
	return Geometry2D.offset_polygon(shape, by, Geometry2D.JOIN_ROUND)


func _draw_pool() -> void:
	for shape: PackedVector2Array in _shapes:
		if Geometry2D.is_polygon_clockwise(shape):
			# A dry place in the middle of the water.
			continue
		_pool.draw_colored_polygon(shape, DEEP)
		for inset: float in [4.0, 11.0]:
			for line: PackedVector2Array in _grown(shape, -inset):
				line.append(line[0])
				_pool.draw_polyline(line, SHINE * Color(1.0, 1.0, 1.0, 4.0 / inset), 1.5)
