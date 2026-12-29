class_name RoostLight
extends Node2D
## A `roost_light circuit=<name>` marker: an ultraviolet floodlight from the early days. It
## burns for a while, then its battery has to recover. The alpha tears its cable when it falls
## into the light.

const GROUP: StringName = &"roost_lights"
const REACH: float = 26.0
const COLOUR: Color = Color("#8f7bff")
const PILOT: Color = Color(0.45, 0.95, 0.5)

## Seconds of light that are left, and seconds until it can be switched on again.
var lit_seconds: float = 0.0
var rest_seconds: float = 0.0

var _light: WorldLight = WorldLight.new()
var _interactable: Interactable = Interactable.new()
var _noise: NoiseEmitter = NoiseEmitter.new()
var _dark: Sprite2D = Assets.sprite(&"sprite.brennock.uv_flood")
var _bright: Sprite2D = Assets.sprite(&"sprite.brennock.uv_flood_on")
var _tuning: TuningTable = Content.tuning(&"brennock")


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	_light.color = COLOUR
	_light.uv = 1.0
	_light.enabled = false
	add_child(_light)
	_interactable.prompt_key = &"brennock.roost.light"
	_interactable.rank = 1
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = REACH
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	_interactable.add_child(shape)
	add_child(_interactable)
	add_child(_noise)


func _ready() -> void:
	add_to_group(GROUP)
	_light.radius_m = _tuning.number("roost_light.radius_m")
	_light.refresh()
	_interactable.hold_seconds = _tuning.number("roost_light.hold_seconds")
	_interactable.condition = func(_actor: Node) -> bool: return is_ready()
	_interactable.interacted.connect(func(_actor: Node) -> void: switch_on())
	for picture: Sprite2D in [_dark, _bright]:
		picture.light_mask = Layers.light_bit(LevelBody.level_of(self))
		add_child(picture)
		move_child(picture, 0)
	_bright.hide()


func _physics_process(delta: float) -> void:
	if lit_seconds > 0.0:
		lit_seconds -= delta
		if lit_seconds <= 0.0:
			_go_out()
	elif rest_seconds > 0.0:
		rest_seconds -= delta
		if rest_seconds <= 0.0:
			queue_redraw()


func is_lit() -> bool:
	return lit_seconds > 0.0


func is_ready() -> bool:
	return lit_seconds <= 0.0 and rest_seconds <= 0.0


func radius() -> float:
	return Units.m(_tuning.number("roost_light.radius_m"))


func switch_on() -> void:
	if not is_ready():
		return
	lit_seconds = _tuning.number("roost_light.lit_seconds")
	_light.enabled = true
	_bright.show()
	queue_redraw()
	Services.audio.play_at(&"sfx.brennock.uv_on", global_position, LevelBody.level_of(self))
	_noise.emit_noise(&"noise.roost.light")


## Every lamp that shines on a place goes out in so many seconds.
static func trip_at(tree: SceneTree, at: Vector2, seconds: float) -> void:
	for node: Node in tree.get_nodes_in_group(GROUP):
		var lamp: RoostLight = node as RoostLight
		if lamp.is_lit() and lamp.global_position.distance_to(at) <= lamp.radius():
			lamp.lit_seconds = minf(lamp.lit_seconds, seconds)


func _go_out() -> void:
	lit_seconds = 0.0
	rest_seconds = _tuning.number("roost_light.rest_seconds")
	_light.enabled = false
	_bright.hide()
	queue_redraw()
	Events.fx.effect_requested.emit(&"fx.sparks", global_position, LevelBody.level_of(self), {})


## The pilot light tells from afar which lamps can be used.
func _draw() -> void:
	if is_ready():
		draw_circle(Vector2(0, -20), 6.0, Color(PILOT, 0.25))
		draw_circle(Vector2(0, -20), 2.5, PILOT)
