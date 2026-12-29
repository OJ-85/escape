class_name AirFlightView
extends Node2D
## Draws an AirFlight from above. It only reads the flight. Everything flying is drawn larger
## than it is, because the camera hangs far higher than it does on foot.

const DARK: Color = Color(0.27, 0.32, 0.42)
const DAWN: Color = Color(0.72, 0.66, 0.62)
const BEAM: Color = Color(0.85, 0.92, 1.0)
const FLARE: Color = Color(1.0, 0.45, 0.2)
## The night is dark, but the player must find the helicopter at a glance.
const BRIGHT: Color = Color(1.8, 1.8, 1.8)
const TRACER: Color = Color(1.0, 0.8, 0.4)
const WARNING: Color = Color(0.95, 0.3, 0.2)
const SMOKE: Color = Color(0.46, 0.45, 0.46, 0.34)
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.35)
const TILE_M: float = 24.0
const TREE_CELL_M: float = 11.0
const CRAFT_SCALE: float = 2.0
const DRONE_SCALE: float = 5.0
const ROTOR_RATE: float = 26.0
const BURST_SECONDS: float = 0.6


class Burst:
	var at: Vector2 = Vector2.ZERO
	var size: float = 1.0
	var left: float = BURST_SECONDS


var flight: AirFlight = null

var _tuning: TuningTable = Content.tuning(&"air")
var _burnt_from: float = _tuning.number("flight.course.burnt_from_m")
var _scale: float = 1.0
var _bursts: Array[Burst] = []
var _tilt: float = 0.0
var _ground: Node2D = Node2D.new()
var _things: Node2D = Node2D.new()
var _glow: Node2D = Node2D.new()
## Held here, because a texture that nobody holds is read from the disk for every tree.
var _textures: Dictionary[StringName, Texture2D] = {}
var _light: Texture2D = Assets.texture(&"sprite.fx.light_round")
var _soft: Texture2D = Assets.texture(&"sprite.fx.particle_soft")


func _ready() -> void:
	_ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	for layer: Node2D in [_ground, _things, _glow]:
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(layer)
	_ground.draw.connect(_draw_ground)
	_things.draw.connect(_draw_things)
	_glow.draw.connect(_draw_glow)


func show_burst(at: Vector2, size: float) -> void:
	var burst: Burst = Burst.new()
	burst.at = at
	burst.size = size
	_bursts.append(burst)


func refresh(delta: float) -> void:
	_tilt = lerpf(_tilt, flight.velocity.y / 27.0 * 0.35, minf(delta * 6.0, 1.0))
	for burst: Burst in _bursts.duplicate():
		burst.left -= delta
		if burst.left <= 0.0:
			_bursts.erase(burst)
	var screen: Vector2 = get_viewport_rect().size
	_scale = screen.y / _tuning.number("flight.view_height_m")
	var eye: Vector2 = Vector2(flight.at.x + 62.0, flight.at.y * 0.6)
	scale = Vector2.ONE * _scale
	position = screen / 2.0 - eye * _scale
	var share: float = clampf((flight.progress() - 0.55) / 0.45, 0.0, 1.0)
	_ground.modulate = DARK.lerp(DAWN, share)
	_things.modulate = DARK.lerp(DAWN, share).lightened(0.25)
	for layer: Node2D in [_ground, _things, _glow]:
		layer.queue_redraw()


## What the screen shows, in metres, with a little to spare.
func _seen() -> Rect2:
	var size: Vector2 = get_viewport_rect().size / _scale
	return Rect2(-position / _scale, size).grow(12.0)


# --- The ground


func _draw_ground() -> void:
	var seen: Rect2 = _seen()
	var line: float = flight.course.line
	_band(&"tile.world.grass", seen, -1000.0, _burnt_from)
	_band(&"tile.buffer.scorched", seen, _burnt_from, line)
	_band(&"tile.world.grass", seen, line, flight.course.length + 1000.0)
	_blotches(seen)
	_trees(seen)
	if seen.end.x > line - 8.0 and seen.position.x < line + 8.0:
		_band(&"tile.world.concrete", seen, line - 4.0, line + 4.0)
		for edge: float in [-4.0, 4.0]:
			var from: Vector2 = Vector2(line + edge, seen.position.y)
			_ground.draw_line(from, Vector2(from.x, seen.end.y), Color(0.1, 0.1, 0.11), 1.2)


func _band(tile: StringName, seen: Rect2, from: float, to: float) -> void:
	var left: float = maxf(seen.position.x, from)
	var right: float = minf(seen.end.x, to)
	if right <= left:
		return
	var texture: Texture2D = _texture(tile)
	var per_metre: float = texture.get_width() / TILE_M
	var source: Rect2 = Rect2(
		Vector2(left, seen.position.y) * per_metre, Vector2(right - left, seen.size.y) * per_metre
	)
	var area: Rect2 = Rect2(left, seen.position.y, right - left, seen.size.y)
	_ground.draw_texture_rect_region(texture, area, source)


## Large dark patches, so that the tiles do not read as a pattern.
func _blotches(seen: Rect2) -> void:
	for cell: Vector2i in _cells(seen.grow(45.0), 38.0):
		var at: Vector2 = (Vector2(cell) + _scatter(cell, 7)) * 38.0
		var radius: float = 22.0 + _scatter(cell, 9).x * 26.0
		var area: Rect2 = Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
		_ground.draw_texture_rect(_soft, area, false, Color(0.0, 0.0, 0.0, 0.3))


func _trees(seen: Rect2) -> void:
	for cell: Vector2i in _cells(seen, TREE_CELL_M):
		var luck: Vector2 = _scatter(cell, 3)
		var at: Vector2 = (Vector2(cell) + _scatter(cell, 1)) * TREE_CELL_M
		if absf(at.x - flight.course.line) < 26.0:
			continue
		var is_burnt: bool = at.x > _burnt_from and at.x < flight.course.line
		if luck.x > (0.14 if is_burnt else 0.72):
			continue
		var id: StringName = &"sprite.world.tree_pine"
		if is_burnt:
			id = &"sprite.world.tree_dead"
		elif luck.y > 0.6:
			id = &"sprite.world.tree_leafy"
		_put(_ground, id, at, luck.y * TAU, 1.3 + luck.y * 0.7)


func _cells(area: Rect2, size: float) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var from: Vector2i = Vector2i((area.position / size).floor())
	var to: Vector2i = Vector2i((area.end / size).floor())
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			result.append(Vector2i(x, y))
	return result


## Always the same two numbers from 0 to 1 for a cell.
func _scatter(cell: Vector2i, salt: int) -> Vector2:
	var value: int = hash(Vector3i(cell.x, cell.y, salt))
	return Vector2((value & 0xFFFF) / 65535.0, ((value >> 16) & 0xFFFF) / 65535.0)


# --- What stands and flies


func _draw_things() -> void:
	var seen: Rect2 = _seen().grow(40.0)
	for beam: AirFlightCourse.Beam in flight.course.beams:
		if seen.has_point(beam.site):
			var turn: float = beam.site.angle_to_point(beam.spot)
			_put(_things, &"sprite.machines.searchlight", beam.site, turn, 2.4)
	for mast: Vector2 in flight.course.masts:
		if seen.has_point(mast):
			_draw_mast(mast)
	for drone: AirFlight.Drone in flight.drones:
		var turn: float = drone.velocity.angle()
		_put(_things, &"sprite.machines.drone", drone.at, turn, DRONE_SCALE, BRIGHT)
	_draw_craft()
	for index: int in flight.course.smokes.size():
		if seen.has_point(flight.course.smokes[index]):
			_draw_smoke(index)
	for shell: AirFlight.Mark in flight.shells:
		var share: float = shell.life / _tuning.number("flight.guns.delay_s")
		var radius: float = _tuning.number("flight.guns.radius_m")
		_things.draw_arc(shell.at, radius, 0.0, TAU, 40, WARNING, 0.5)
		_things.draw_arc(shell.at, radius * share, 0.0, TAU, 32, Color(WARNING, 0.6), 0.3)


func _draw_mast(at: Vector2) -> void:
	var steel: Color = Color(1.0, 0.95, 0.9)
	for corner: Vector2 in [Vector2(6, 6), Vector2(-6, 6), Vector2(6, -6), Vector2(-6, -6)]:
		_things.draw_line(at, at + corner, Color(steel, 0.35), 0.15)
	var reach: float = _tuning.number("flight.mast.radius_m")
	var body: Rect2 = Rect2(at - Vector2.ONE * reach * 0.7, Vector2.ONE * reach * 1.4)
	_things.draw_rect(body, Color(0.12, 0.12, 0.13))
	_things.draw_rect(body, steel, false, 0.35)
	_things.draw_line(body.position, body.end, steel, 0.3)
	_things.draw_line(
		Vector2(body.end.x, body.position.y), Vector2(body.position.x, body.end.y), steel, 0.3
	)


func _draw_craft() -> void:
	var shadow: Vector2 = flight.at + Vector2(5.0, 8.0)
	_put(_things, &"sprite.air.helicopter", shadow, _tilt, CRAFT_SCALE, SHADOW)
	_put(_things, &"sprite.air.helicopter", flight.at, _tilt, CRAFT_SCALE, BRIGHT)
	var hub: Vector2 = flight.at + Vector2(0.6, 0.0).rotated(_tilt) * CRAFT_SCALE
	_put(_things, &"sprite.air.rotor", hub, flight.seconds * ROTOR_RATE, CRAFT_SCALE)


func _draw_smoke(index: int) -> void:
	var middle: Vector2 = flight.course.smokes[index]
	var radius: float = flight.course.smoke_radii[index]
	for puff: int in 9:
		var luck: Vector2 = _scatter(Vector2i(index, puff), 5)
		var turn: float = luck.x * TAU + flight.seconds * 0.05
		var at: Vector2 = middle + Vector2.from_angle(turn) * radius * 0.55 * luck.y
		var size: float = radius * (1.1 + 0.4 * luck.x)
		var area: Rect2 = Rect2(at - Vector2.ONE * size, Vector2.ONE * size * 2.0)
		_things.draw_texture_rect(_soft, area, false, SMOKE)


func _draw_glow() -> void:
	var seen: Rect2 = _seen().grow(60.0)
	for beam: AirFlightCourse.Beam in flight.course.beams:
		if seen.has_point(beam.site) or seen.has_point(beam.spot):
			_draw_beam(beam)
	for index: int in flight.course.masts.size():
		if fmod(flight.seconds + index * 0.37, 1.4) < 0.7:
			_halo(flight.course.masts[index], 7.0, Color(WARNING, 0.9))
	for drone: AirFlight.Drone in flight.drones:
		_halo(drone.at, 7.0, Color(WARNING if drone.is_hunting else BEAM, 0.7))
	for flare: AirFlight.Mark in flight.flares:
		_halo(flare.at, 27.0 + sin(flight.seconds * 41.0) * 1.5, FLARE)
		_halo(flare.at, 6.0, Color.WHITE)
	for shot: AirFlight.Shot in flight.shots:
		var tail: Vector2 = shot.at - shot.velocity.normalized() * 7.0
		_glow.draw_line(tail, shot.at, TRACER, 0.7)
	for burst: Burst in _bursts:
		var share: float = burst.left / BURST_SECONDS
		_halo(burst.at, burst.size * (1.6 - share * 0.6), Color(FLARE, share))


func _draw_beam(beam: AirFlightCourse.Beam) -> void:
	var radius: float = _tuning.number("flight.course.light_radius_m")
	var side: Vector2 = beam.site.direction_to(beam.spot).orthogonal() * radius * 0.8
	var near: Color = Color(BEAM, 0.22)
	var far: Color = Color(BEAM, 0.05)
	if beam.site.distance_to(beam.spot) > 2.0:
		var points: PackedVector2Array = [beam.site, beam.spot + side, beam.spot - side]
		_glow.draw_polygon(points, PackedColorArray([near, far, far]))
	var colour: Color = Color(1.0, 0.8, 0.7) if beam.is_on_prey else BEAM
	# The whole of the disc sees, so its edge has to show.
	_glow.draw_circle(beam.spot, radius, Color(colour, 0.14))
	_halo(beam.spot, radius * 1.35, Color(colour, 0.75))


func _halo(at: Vector2, radius: float, colour: Color) -> void:
	var area: Rect2 = Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	_glow.draw_texture_rect(_light, area, false, colour)


func _put(
	on: Node2D, id: StringName, at: Vector2, turn: float, size: float, tint: Color = Color.WHITE
) -> void:
	on.draw_set_transform(at, turn, Vector2.ONE * size * Units.ART_SCALE / Units.PER_METRE)
	on.draw_texture(_texture(id), -Assets.pivot(id), tint)
	on.draw_set_transform(Vector2.ZERO)


func _texture(id: StringName) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = Assets.texture(id)
	return _textures[id]
