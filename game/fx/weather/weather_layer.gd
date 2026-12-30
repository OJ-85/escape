class_name WeatherLayer
extends Node2D
## One picture over the whole screen that takes light like everything else: either what is in the
## air, above the people, or what lies on the ground, below them.

const AIR: Shader = preload("res://game/fx/weather/weather_air.gdshader")
const GROUND: Shader = preload("res://game/fx/weather/weather_ground.gdshader")
const GROUND_DRY: Shader = preload("res://game/fx/weather/weather_ground_dry.gdshader")
## Less water or ash than this cannot be seen on the ground.
const DRY: float = 0.002
const NOISE: StringName = &"sprite.fx.weather_noise"
## Relative to the level that is seen. The ground of a map is at -49 and its walls are at -30.
const AIR_Z: int = 49
const GROUND_Z: int = -48
## The camera may still move after this node has placed itself, so cover a little more.
const MARGIN: float = 0.1

var _material: ShaderMaterial = ShaderMaterial.new()
var _z: int = 0


static func create(shader: Shader) -> WeatherLayer:
	var layer: WeatherLayer = WeatherLayer.new()
	layer._z = AIR_Z if shader == AIR else GROUND_Z
	layer._material.shader = shader
	layer.material = layer._material
	return layer


func _init() -> void:
	top_level = true
	z_as_relative = false


func _ready() -> void:
	_material.set_shader_parameter(&"noise", Assets.texture(NOISE))
	_material.set_shader_parameter(&"per_metre", Units.PER_METRE)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2.ONE), Color.WHITE)


func show_over(view: Rect2, level: Layers.Level, values: Dictionary[StringName, Variant]) -> void:
	var area: Rect2 = view.grow(maxf(view.size.x, view.size.y) * MARGIN)
	global_transform = Transform2D(0.0, area.size, 0.0, area.position)
	z_index = Layers.z_for(level) + _z
	light_mask = Layers.light_bit(level)
	if _material.shader != AIR:
		var lying: float = maxf(values[&"wetness"] as float, values[&"ash_cover"] as float)
		var wanted: Shader = GROUND_DRY if lying < DRY else GROUND
		if _material.shader != wanted:
			_material.shader = wanted
	for value: StringName in values:
		_material.set_shader_parameter(value, values[value])
