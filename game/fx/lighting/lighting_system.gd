class_name LightingSystem
extends Node2D
## World system that drives the ambient light from GameClock, holds the weather that sight and
## light react to, and keeps shadow-casting lights within the frame budget.

signal weather_changed(fog: float, rain: float)

## Sandboxes show plain light unless their root is in this group, so that a screenshot of one
## feature does not change with the look of another. Real worlds are always presented.
const PRESENTED_GROUP: StringName = &"senses_presented"
const SHADOWS: StringName = &"setting.video.shadows"
const LOW: String = "low"
const SHADOW_LIMIT := 12

## Off means that light and sight are still measured, but the picture is left alone.
var presented: bool = true
## The level whose ambient light fills the screen.
var view_level: Layers.Level = Layers.Level.STREET
## Both from 0 to 1. Set them with set_weather.
var fog: float = 0.0
var rain: float = 0.0

var _sky: Color = Color.WHITE
var _sky_exposure: float = 1.0
var _below: Color = Color.BLACK
var _modulate: CanvasModulate = CanvasModulate.new()
var _sun: SkySun = SkySun.new()
var _shadows: SkyShadows = SkyShadows.new()
var _tuning: TuningTable = Content.tuning(&"senses")


## The lighting of the current world, or null in menus.
static func current(tree: SceneTree) -> LightingSystem:
	var world: WorldRoot = WorldRoot.current(tree)
	return world.get_node_or_null(^"Lighting") as LightingSystem if world != null else null


func _ready() -> void:
	var host: Node = get_parent().get_parent()
	presented = not host is Sandbox or host.is_in_group(PRESENTED_GROUP)
	add_child(_modulate)
	add_child(_sun)
	add_child(_shadows)
	if presented and DisplayServer.get_name() != "headless":
		var events := Events.domain(&"world_map") as WorldMapEvents
		events.chunk_loaded.connect(_shade)
		var world := get_parent() as WorldRoot
		if world != null:
			for level: Layers.Level in [Layers.Level.STREET, Layers.Level.BELOW, Layers.Level.ROOF]:
				world.level_container(level).child_entered_tree.connect(GroundShade.fitting)
		var streamer := WorldStreamer.current(get_tree())
		if streamer != null:
			for chunk: MapChunk in streamer.chunks():
				if chunk.is_built:
					_shade(chunk)
	# After everything that moves lights or the clock this frame.
	process_priority = 50
	process_physics_priority = 50
	_process(0.0)


## Before anything measures light in this tick.
func _physics_process(_delta: float) -> void:
	_read_sky()


func _process(_delta: float) -> void:
	_read_sky()
	var shown: Color = ambient(view_level)
	_modulate.visible = presented
	_modulate.color = shown
	_sun.enabled = false
	var is_outside: bool = presented and view_level != Layers.Level.BELOW
	if is_outside:
		_modulate.color = _sun.take_from(shown, weather_scale("sky"))
	_shadows.show_for(_sun, view_level, is_outside and shadow_quality() != LOW)
	for node: Node in get_tree().get_nodes_in_group(InteriorShade.GROUP):
		var interior: InteriorShade = node as InteriorShade
		if presented:
			interior.shade(shown)
		else:
			interior.clear()
	_limit_shadows()


## How many and how fine the shadows are. Only the picture: what anyone sees is worked out apart.
static func shadow_quality() -> String:
	return Settings.value(SHADOWS) as String


## The hook for a weather feature. It decides when it rains; this decides what that does.
func set_weather(new_fog: float, new_rain: float) -> void:
	fog = clampf(new_fog, 0.0, 1.0)
	rain = clampf(new_rain, 0.0, 1.0)
	weather_changed.emit(fog, rain)


func ambient(level: Layers.Level) -> Color:
	return _below if level == Layers.Level.BELOW else _sky


## Ambient exposure at a place, from 0 to 1. Lower inside an InteriorShade.
func ambient_exposure(point: Vector2, level: Layers.Level) -> float:
	var share: float = 1.0
	for node: Node in get_tree().get_nodes_in_group(InteriorShade.GROUP):
		var interior: InteriorShade = node as InteriorShade
		if interior.level == level and interior.covers(point):
			share = minf(share, interior.daylight)
	return _exposure_on(level) * share


## 0 in the middle of the night and 1 by day, whatever the weather is.
func daylight() -> float:
	return AmbientLight.sky_exposure(GameClock.phase(), GameClock.phase_progress())


## How much the weather leaves of something, from the tuning values fog_* and rain_*.
func weather_scale(section: String, suffix: String = "scale") -> float:
	var in_fog: float = _tuning.number("%s.fog_%s" % [section, suffix])
	var in_rain: float = _tuning.number("%s.rain_%s" % [section, suffix])
	return lerpf(1.0, in_fog, fog) * lerpf(1.0, in_rain, rain)


func _shade(chunk: MapChunk) -> void:
	GroundShade.watch(chunk)


## Lights nearest to the middle of the screen keep their shadows.
func _limit_shadows() -> void:
	var lights: Array[PointLight2D] = []
	for node: Node in get_tree().get_nodes_in_group(Groups.LIGHT_SOURCE):
		# Flashes that expose a target also join LIGHT_SOURCE, as plain PointLight2Ds.
		var light := node as PointLight2D
		if light == null:
			continue
		if not light.enabled or (light is WorldLight and not (light as WorldLight).casts_shadow):
			light.shadow_enabled = false
			continue
		lights.append(light)
	var quality: String = shadow_quality()
	var allowed := mini(SHADOW_LIMIT, _tuning.integer("lights.max_shadows.%s" % quality))
	if lights.size() > allowed:
		var view: Transform2D = get_canvas_transform().affine_inverse()
		var centre: Vector2 = view * get_viewport_rect().get_center()
		lights.sort_custom(
			func(a: PointLight2D, b: PointLight2D) -> bool:
				return _distance_to_edge(a, centre) < _distance_to_edge(b, centre)
		)
	for index: int in lights.size():
		lights[index].shadow_enabled = index < allowed
		lights[index].shadow_filter = (
			Light2D.SHADOW_FILTER_NONE if quality == LOW else Light2D.SHADOW_FILTER_PCF5
		)


## Kept for the tick, because every light sensor asks for it.
func _read_sky() -> void:
	_below = AmbientLight.below()
	var colour: Color = AmbientLight.sky(GameClock.phase(), GameClock.phase_progress())
	_sky = Color(colour * weather_scale("ambient"), 1.0)
	_sky_exposure = daylight() * weather_scale("ambient")


func _exposure_on(level: Layers.Level) -> float:
	return AmbientLight.exposure(_below) if level == Layers.Level.BELOW else _sky_exposure


func _distance_to_edge(light: PointLight2D, point: Vector2) -> float:
	var radius := 0.
	if light is WorldLight:
		radius = Units.m((light as WorldLight).radius_m)
	elif light.texture != null:
		radius = light.texture.get_width() * light.texture_scale * .5
	return light.global_position.distance_to(point) - radius
