class_name AirHelicopter
extends Node2D
## An `air_helicopter` marker: the medevac helicopter at Tanner Field. The map lays low cells
## under it, so this only shows it and says where it can be worked on and torn at.

const GROUP: StringName = &"air_helicopter"
const LOOP: StringName = &"sfx.gavel.rotors"
## In metres from the middle, a little inside of the low cells.
const WEAK_SPOTS: Array[Vector2] = [
	Vector2(-2.6, -1.3), Vector2(2.6, -1.3), Vector2(-2.6, 1.3), Vector2(2.6, 1.3)
]
const FULL_SPIN: float = 26.0

## From 0, still, to 1, ready to lift.
var spin: float = 0.0:
	set = _set_spin

## Whether the missing rotor blade is back.
var is_whole: bool = false:
	set = _set_whole

var _rotor: Sprite2D = null
var _voice: int = 0
var _targets: Array[AirTarget] = []

@onready var patch_spot: Interactable = $Patch/Interactable


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var level: Layers.Level = LevelBody.level_of(self)
	var body: Sprite2D = Assets.sprite(&"sprite.air.helicopter")
	_rotor = Assets.sprite(&"sprite.air.rotor_short")
	_rotor.position.x = Units.m(0.6)
	_rotor.z_index = 45
	for sprite: Sprite2D in [body, _rotor]:
		sprite.light_mask = Layers.light_bit(level)
		add_child(sprite)
	for at: Vector2 in WEAK_SPOTS:
		var target: AirTarget = AirTarget.new()
		target.position = at * Units.PER_METRE
		(target.get_child(0) as LevelBody).level = level
		add_child(target)
		_targets.append(target)
	patch_spot.enabled = false


func _process(delta: float) -> void:
	_rotor.rotation += spin * FULL_SPIN * delta


## Lets the infected at it, and tells `on_hit(amount)` what they do.
func expose(is_exposed: bool, on_hit: Callable = Callable()) -> void:
	for target: AirTarget in _targets:
		target.on_hit = on_hit
		target.set_active(is_exposed)


func _set_spin(value: float) -> void:
	if (value > 0.0) != (spin > 0.0) and is_inside_tree():
		if value > 0.0:
			_voice = Services.audio.play_on(LOOP, self)
		else:
			Services.audio.stop(_voice, 1.0)
	spin = value


func _set_whole(value: bool) -> void:
	if value != is_whole and _rotor != null:
		_rotor.texture = Assets.texture(&"sprite.air.rotor" if value else &"sprite.air.rotor_short")
	is_whole = value
