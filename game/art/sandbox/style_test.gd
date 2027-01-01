class_name ArtStyleTest
extends Node2D
## The picture that defines the look of the game: a street in Millrace with every kind of
## asset in it. It brings its own light, so that it changes only when the art does.

const NIGHT_AMBIENT: Color = Color(0.125, 0.15, 0.215)
const DAY_AMBIENT: Color = Color(0.70, 0.69, 0.66)
const SHADOW_COLOUR: Color = Color(0.0, 0.0, 0.0, 0.85)
## High enough that flat ground far from a lamp still catches it.
const LIGHT_HEIGHT: float = 110.0
const WALL_THICKNESS: float = 0.36
const FLAT: int = -45
const STANDING: int = 0
const OVERHEAD: int = 45

## Ground textures: x, y, width and height in metres. Later ones lie on top.
const GROUND: Array[Array] = [
	["tile.world.grass", -20.0, -12.0, 40.0, 13.0],
	["tile.world.dirt", 6.0, -1.0, 1.6, 1.6],
	["tile.world.gravel", -13.4, -12.0, 4.2, 12.6],
	["tile.world.concrete", -20.0, 0.5, 40.0, 2.0],
	["tile.world.asphalt", -20.0, 2.5, 40.0, 6.6],
	["tile.world.concrete", -20.0, 9.1, 40.0, 4.0],
	["tile.world.floor_lino", 3.0, -9.0, 5.2, 8.0],
	["tile.world.floor_wood", 8.2, -9.0, 6.8, 8.0],
]
## Walls from one point to another. The gaps are doors and windows.
const WALLS: Array[Array] = [
	[3.0, -9.0, 15.0, -9.0],
	[3.0, -9.0, 3.0, -1.0],
	[3.0, -1.0, 6.2, -1.0],
	[7.4, -1.0, 10.2, -1.0],
	[12.2, -1.0, 15.0, -1.0],
	[15.0, -9.0, 15.0, -1.0],
	[8.2, -9.0, 8.2, -5.6],
	[8.2, -4.2, 8.2, -1.0],
]
## Things on the ground: ID, x, y, degrees.
const MARKS: Array[Array] = [
	["sprite.world.road_line", -13.0, 5.8, 0.0],
	["sprite.world.road_line", -9.0, 5.8, 0.0],
	["sprite.world.road_line", -5.0, 5.8, 0.0],
	["sprite.world.road_line", -1.0, 5.8, 0.0],
	["sprite.world.road_line", 3.0, 5.8, 0.0],
	["sprite.world.road_line", 7.0, 5.8, 0.0],
	["sprite.world.road_line", 11.0, 5.8, 0.0],
	["sprite.world.road_line", 15.0, 5.8, 0.0],
	["sprite.world.crosswalk", 10.6, 5.8, 0.0],
	["sprite.world.crosswalk", 11.6, 5.8, 0.0],
	["sprite.world.crosswalk", 12.6, 5.8, 0.0],
	["sprite.world.crosswalk", 13.6, 5.8, 0.0],
	["sprite.world.skid", -9.6, 6.9, -9.0],
	["sprite.world.oil_stain", -4.4, 6.1, 0.0],
	["sprite.world.manhole", 1.6, 7.2, 20.0],
	["sprite.world.drain", -1.4, 2.8, 0.0],
	["sprite.world.puddle", 4.4, 4.4, 8.0],
	["sprite.world.puddle", -11.6, 3.6, 160.0],
	["sprite.world.leaves", -8.2, 1.4, 0.0],
	["sprite.world.leaves", 1.6, 2.3, 90.0],
	["sprite.world.leaves_small", -2.6, 0.9, 40.0],
	["sprite.world.leaves_small", 9.4, 2.4, 10.0],
	["sprite.world.leaves", -5.8, -3.6, 200.0],
	["sprite.world.papers", 8.6, 3.4, 30.0],
	["sprite.world.papers", 5.2, -5.4, 100.0],
	["sprite.world.rubble", 11.4, -0.3, 0.0],
	["sprite.fx.blood_drag", 6.5, -1.7, -84.0],
	["sprite.fx.blood_pool", 6.3, -3.9, 40.0],
	["sprite.fx.blood_splat_1", 1.4, 1.5, -22.0],
	["sprite.fx.blood_splat_3", 3.2, 2.7, 15.0],
	["sprite.fx.blood_splat_2", -4.6, 4.0, 120.0],
	["sprite.fx.scorch", 14.2, 7.2, 0.0],
]
## Things that stand: ID, x, y, degrees, and the size of the shadow box in metres.
const PROPS: Array[Array] = [
	["sprite.world.car_sedan", -5.6, 5.3, -21.0, 4.3, 1.6],
	["sprite.world.car_burnt", 14.4, 7.4, 168.0, 4.3, 1.6],
	["sprite.world.car_sedan_cream", -11.3, -4.4, 88.0, 4.3, 1.6],
	["sprite.world.dumpster", 0.4, -7.4, 90.0, 1.8, 1.0],
	["sprite.world.trash_bag", 0.9, -5.9, 10.0, 0.0, 0.0],
	["sprite.world.trash_bag", 0.2, -5.7, 130.0, 0.0, 0.0],
	["sprite.world.barrel", 2.2, -0.4, 0.0, 0.5, 0.5],
	["sprite.world.barrel_blue", 1.7, -1.0, 50.0, 0.5, 0.5],
	["sprite.world.tyre", -8.4, -1.0, 0.0, 0.0, 0.0],
	["sprite.world.barrier", 9.2, 3.6, 78.0, 0.0, 0.0],
	["sprite.world.barrier", 9.0, 7.7, 101.0, 0.0, 0.0],
	["sprite.world.traffic_cone", 8.4, 5.4, 12.0, 0.0, 0.0],
	["sprite.world.traffic_cone", 7.5, 6.6, 40.0, 0.0, 0.0],
	["sprite.world.hydrant", -8.9, 1.9, 0.0, 0.0, 0.0],
	["sprite.world.mailbox", -7.7, 0.9, 90.0, 0.0, 0.0],
	["sprite.world.fence_wood", -6.8, -0.1, 0.0, 3.9, 0.08],
	["sprite.world.fence_wood", -2.8, -0.1, 0.0, 3.9, 0.08],
	["sprite.world.bush", -4.4, -1.2, 0.0, 0.0, 0.0],
	["sprite.world.bush", -1.6, -2.0, 100.0, 0.0, 0.0],
	["sprite.world.bush", -14.2, -0.6, 40.0, 0.0, 0.0],
	["sprite.world.counter", 5.2, -8.3, 0.0, 0.0, 0.0],
	["sprite.world.fridge", 3.7, -6.9, 180.0, 0.6, 0.6],
	["sprite.world.table_kitchen", 5.4, -5.9, 12.0, 0.0, 0.0],
	["sprite.world.chair", 4.6, -4.8, -70.0, 0.0, 0.0],
	["sprite.world.uv_lamp", 4.1, -2.0, -20.0, 0.0, 0.0],
	["sprite.world.generator", 9.2, -8.1, 0.0, 0.0, 0.0],
	["sprite.world.workbench", 12.0, -8.2, 0.0, 0.0, 0.0],
	["sprite.world.bed", 13.5, -5.7, 90.0, 0.0, 0.0],
	["sprite.world.sofa", 9.0, -2.6, -90.0, 0.0, 0.0],
	["sprite.world.shelf", 13.6, -1.6, 180.0, 0.0, 0.0],
	["sprite.world.window_frame", 10.7, -1.0, 0.0, 0.0, 0.0],
	["sprite.world.window_frame", 11.7, -1.0, 180.0, 0.0, 0.0],
	["sprite.world.barricade", 11.0, -0.8, 0.0, 0.0, 0.0],
	["sprite.world.door_wood", 6.2, -1.0, 62.0, 0.0, 0.0],
]

var _night: bool = true
var _ambient: CanvasModulate = CanvasModulate.new()
var _lights: Node2D = Node2D.new()
var _player: ArtRig = null

@onready var _camera: Camera2D = $Camera


func _ready() -> void:
	GameClock.running = false
	GameClock.set_time(1, 23.0)
	add_child(_ambient)
	add_child(_lights)
	add_child(PostStack.new())
	_build_street()
	_build_people()
	_light()


## `params` may hold an "hour", and a camera: "at" in metres and "zoom".
func golden_setup(params: Dictionary) -> void:
	var hour: float = params.get("hour", 23.0)
	GameClock.set_time(1, hour)
	_night = GameClock.is_night()
	var at: Array = params.get("at", [0.0, 0.0])
	_camera.position = _m(at[0] as float, at[1] as float)
	_camera.zoom = Vector2.ONE * (params.get("zoom", 2.0) as float)
	_camera.reset_smoothing()
	_light()


func _build_street() -> void:
	for area: Array in GROUND:
		_add_ground(area)
	for mark: Array in MARKS:
		_add(StringName(mark[0] as String), _m(mark[1], mark[2]), mark[3] as float, FLAT)
	for prop: Array in PROPS:
		var at: Vector2 = _m(prop[1], prop[2])
		var node: Node2D = _add(StringName(prop[0] as String), at, prop[3] as float, STANDING)
		if prop[4] as float > 0.0:
			_add_occluder(at, _m(prop[4], prop[5]), node.rotation)
	for wall: Array in WALLS:
		_add_wall(_m(wall[0], wall[1]), _m(wall[2], wall[3]))
	_add(&"sprite.world.lamp_post", _m(-10.2, 2.0), 68.0, OVERHEAD)
	_add(&"sprite.world.tree_dead", _m(-3.6, -4.6), 15.0, OVERHEAD)
	_add(&"sprite.world.tree_dead", _m(-15.2, -3.2), 80.0, OVERHEAD)


func _build_people() -> void:
	_player = _add_rig("player", _m(-2.4, 3.9), -20.0, 9.0)
	_player.hold(&"hand_r", &"sprite.weapons.pipe")
	_player.hold(&"hand_l", &"sprite.weapons.torch")
	_player.set_stance(&"aim")
	_add_rig("husk", _m(1.7, 1.9), 158.0, 14.0).show_state(3)
	_add_rig("husk", _m(3.0, 3.9), 176.0, 41.0).show_state(3)
	_add_rig("sprinter", _m(4.6, 1.2), 160.0, 23.0, 5.5).show_state(3)
	_add_rig("husk", _m(9.2, 1.6), -150.0, 30.0)
	_add_rig("husk", _m(-0.4, 7.7), 35.0, 0.0).show_state(6)
	_add_rig("husk", _m(12.0, -4.0), 100.0, 7.0).show_state(0)
	_add(&"sprite.fx.blood_pool", _m(-0.6, 7.7), 70.0, FLAT)


## The rig is run for a moment, so that the still picture catches it in mid-stride.
func _add_rig(kind: String, at: Vector2, degrees: float, frames: float, mps: float = 1.3) -> ArtRig:
	var scene: PackedScene = load("res://game/art/rig/%s_rig.tscn" % kind)
	var rig: ArtRig = scene.instantiate() as ArtRig
	rig.position = at
	rig.rotation_degrees = degrees
	add_child(rig)
	rig.velocity = Vector2.from_angle(rig.rotation) * Units.m(mps) * signf(frames)
	for _frame: int in 60 + roundi(frames):
		rig.advance(1.0 / 60.0)
	rig.set_process(false)
	# Lets the stance fade in once the caller has chosen it.
	_settle.call_deferred(rig)
	return rig


func _settle(rig: ArtRig) -> void:
	for _frame: int in 60:
		rig.advance(1.0 / 60.0)


func _light() -> void:
	for light: Node in _lights.get_children():
		light.queue_free()
	_ambient.color = NIGHT_AMBIENT if _night else DAY_AMBIENT
	if not _night:
		var sun: DirectionalLight2D = DirectionalLight2D.new()
		sun.rotation_degrees = -38.0
		sun.height = 0.55
		sun.energy = 0.75
		sun.color = Color(1.0, 0.93, 0.80)
		sun.shadow_enabled = false
		_lights.add_child(sun)
		return
	# Keep pavement detail where the three stronger beams meet.
	# Torch, headlights, street lamp, ultraviolet lamp, and a moon that only hints at shapes.
	var beam: Vector2 = _player.position + Vector2(12.0, -6.0).rotated(_player.rotation)
	_add_light(&"sprite.fx.light_cone", beam, 30.0, Color(1.0, 0.93, 0.78), 1.55, -20.0)
	for side: float in [-0.58, 0.58]:
		var lamp: Vector2 = (
			_m(-5.6, 5.3) + Units.m(1.0) * Vector2(2.3, side).rotated(deg_to_rad(-21.0))
		)
		_add_light(
			&"sprite.fx.light_cone", lamp, 13.0, Color(1.0, 0.86, 0.62), 0.72, -21.0 + side * 8.0
		)
	_add_light(&"sprite.fx.light_round", _m(-9.6, 3.6), 15.0, Color(1.0, 0.62, 0.27), 1.7)
	_add_light(&"sprite.fx.light_round", _m(4.3, -2.3), 13.0, Color(0.52, 0.36, 1.0), 1.9)
	_add_light(&"sprite.fx.light_round", _m(14.6, 7.0), 7.0, Color(1.0, 0.42, 0.14), 1.5)
	var moon: DirectionalLight2D = DirectionalLight2D.new()
	moon.rotation_degrees = 35.0
	moon.height = 0.5
	moon.energy = 0.16
	moon.color = Color(0.6, 0.75, 1.0)
	_lights.add_child(moon)


func _add_light(
	id: StringName, at: Vector2, metres: float, colour: Color, energy: float, degrees: float = 0.0
) -> void:
	var light: PointLight2D = PointLight2D.new()
	light.texture = Assets.texture(id)
	light.texture_scale = Units.m(metres) / light.texture.get_width()
	light.position = at
	light.rotation_degrees = degrees
	light.color = colour
	light.energy = energy
	light.height = LIGHT_HEIGHT
	light.range_z_min = -4096
	light.range_z_max = 4096
	light.shadow_enabled = true
	light.shadow_color = SHADOW_COLOUR
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_filter_smooth = 2.5
	_lights.add_child(light)


func _add_ground(area: Array) -> void:
	var size: Vector2 = _m(area[3], area[4])
	_add_textured(StringName(area[0] as String), Rect2(_m(area[1], area[2]), size), FLAT - 4)


func _add_textured(id: StringName, area: Rect2, z: int) -> void:
	var shape: Polygon2D = Polygon2D.new()
	shape.texture = Assets.texture(id)
	shape.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	shape.texture_scale = Vector2.ONE / Units.ART_SCALE
	shape.polygon = [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y)
	]
	shape.z_index = z
	add_child(shape)


func _add_wall(from: Vector2, to: Vector2) -> void:
	var half: float = Units.m(WALL_THICKNESS) * 0.5
	var area: Rect2 = Rect2(from, to - from).abs().grow(half)
	_add_textured(&"tile.world.wall_brick", area, STANDING + 2)
	# The occluder is thinner than the wall, so light still catches its edge.
	_add_occluder(area.get_center(), area.size - Vector2.ONE * half, 0.0)


func _add_occluder(at: Vector2, size: Vector2, angle: float) -> void:
	var half: Vector2 = size / 2.0
	var occluder: LightOccluder2D = LightOccluder2D.new()
	occluder.occluder = OccluderPolygon2D.new()
	occluder.occluder.polygon = [-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]
	occluder.occluder.cull_mode = OccluderPolygon2D.CULL_CLOCKWISE
	occluder.position = at
	occluder.rotation = angle
	add_child(occluder)


func _add(id: StringName, at: Vector2, degrees: float, z: int) -> Sprite2D:
	var sprite: Sprite2D = Assets.sprite(id)
	sprite.position = at
	sprite.rotation_degrees = degrees
	sprite.z_index = z
	add_child(sprite)
	return sprite


func _m(x: float, y: float) -> Vector2:
	return Vector2(Units.m(x), Units.m(y))
