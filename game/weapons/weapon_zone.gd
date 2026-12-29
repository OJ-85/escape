class_name WeaponZone
extends Node2D
## What a throwable leaves behind for a while: fire, violet light or a string of bangs. Built from
## the `zone` of a ThrowableDef. Lives for seconds, so it is not saved.

const DAMAGE_SECONDS: float = 0.5
const EFFECT_SECONDS: float = 0.1
const DRAW_ORDER: int = 15
const FLAME_SPEED_MPS: float = 0.6
const FADE_SECONDS: float = 1.0

var _data: Dictionary = {}
var _thrower: Node = null
var _team: StringName = &""
var _left: float = 0.0
var _until_damage: float = 0.0
var _until_noise: float = 0.0
var _until_effect: float = 0.0
var _voice: int = AudioService.NO_VOICE
var _light: WorldLight = null
var _brightness: float = 0.0


func _init(data: Dictionary, thrower: Node, team: StringName) -> void:
	_data = data
	_thrower = thrower
	_team = team
	_left = data["seconds"] as float
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	add_child(NoiseEmitter.new())


func _ready() -> void:
	NoiseEmitter.of(self).team = _team
	if _data.has("sound"):
		_voice = Services.audio.play_on(StringName(_data["sound"] as String), self)
	if _data.has("light"):
		_add_light(_data["light"] as Dictionary)
	for cloud: Dictionary in _data.get("flames", []):
		_add_flames(cloud)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		if _voice != AudioService.NO_VOICE:
			Services.audio.stop(_voice, FADE_SECONDS)
		queue_free()
		return
	if _light != null and _left < FADE_SECONDS:
		_light.brightness = _brightness * _left / FADE_SECONDS
		_light.energy = _light.brightness
	modulate.a = minf(_left / FADE_SECONDS, 1.0)
	_until_damage -= delta
	_until_noise -= delta
	_until_effect -= delta
	if _data.has("damage_per_second") and _until_damage <= 0.0:
		_until_damage += DAMAGE_SECONDS
		var damage: Dictionary = {
			"type": _data["type"],
			"amount": (_data["damage_per_second"] as float) * DAMAGE_SECONDS,
		}
		var radius_m: float = _data["radius_m"] as float
		var level: Layers.Level = LevelBody.level_of(self)
		WeaponBlast.hurt(self, global_position, level, radius_m, damage, 1.0, _thrower)
	if _data.has("noise") and _until_noise <= 0.0:
		_until_noise += _data["noise_seconds"] as float
		NoiseEmitter.of(self).emit_noise(StringName(_data["noise"] as String))
	if _data.has("effect") and _until_effect <= 0.0:
		_until_effect += EFFECT_SECONDS
		_show_effect(StringName(_data["effect"] as String))


## Somewhere inside. Looks only.
func _show_effect(id: StringName) -> void:
	var reach: float = Units.m(_data.get("radius_m", 0.0) as float) * 0.85
	var offset: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * reach
	Events.fx.effect_requested.emit(id, global_position + offset, LevelBody.level_of(self), {})


func _add_light(data: Dictionary) -> void:
	_brightness = data["brightness"] as float
	_light = WorldLight.new()
	_light.radius_m = data["radius_m"] as float
	_light.brightness = _brightness
	_light.uv = data.get("uv", 0.0) as float
	_light.flicker = data.get("flicker", 0.0) as float
	_light.color = Color.html(data["colour"] as String)
	add_child(_light)


func _add_flames(data: Dictionary) -> void:
	var cloud: CPUParticles2D = CPUParticles2D.new()
	cloud.texture = Assets.texture(&"sprite.fx.particle_soft")
	cloud.amount = data["count"] as int
	cloud.lifetime = data["seconds"] as float
	cloud.lifetime_randomness = 0.5
	cloud.preprocess = cloud.lifetime
	cloud.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = Units.m(_data.get("radius_m", 0.0) as float) * 0.85
	cloud.gravity = Vector2.ZERO
	cloud.spread = 180.0
	cloud.initial_velocity_max = Units.m(FLAME_SPEED_MPS)
	var size: float = Units.m(data["size_m"] as float) / cloud.texture.get_height()
	cloud.scale_amount_min = size * 0.5
	cloud.scale_amount_max = size * 1.2
	var colour: Color = Color(Color.html(data["colour"] as String), data["opacity"] as float)
	var ramp: Gradient = Gradient.new()
	ramp.offsets = [0.0, 0.25, 1.0]
	ramp.colors = [Color(colour, 0.0), colour, Color(colour, 0.0)]
	cloud.color_ramp = ramp
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	cloud.material = glow
	cloud.z_index = DRAW_ORDER
	add_child(cloud)
