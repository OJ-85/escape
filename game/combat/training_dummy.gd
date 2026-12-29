class_name CombatTrainingDummy
extends CharacterBody2D
## The reference target: takes hits like an ordinary body, falls, and stands up again.
## With `attack_every_seconds` it also strikes, to practise blocking.

const HURT_COLOUR: Color = Color(0.75, 0.3, 0.25)
const STAGGER_COLOUR: Color = Color(0.85, 0.7, 0.3)
const STANDING_COLOUR: Color = Color(0.62, 0.5, 0.34)
const FALLEN_COLOUR: Color = Color(0.3, 0.27, 0.24)
const CRIPPLED_SCALE: Vector2 = Vector2(1.0, 0.7)

@export var profile: StringName = &"default"
## 0 for a dummy that never strikes.
@export var attack_every_seconds: float = 0.0

var _home: Vector2 = Vector2.ZERO
var _until_attack: float = 0.0
var _until_reset: float = 0.0
var _flash_left: float = 0.0

@onready var _health: HealthComponent = $Health
@onready var _body: CombatBody = $CombatBody
@onready var _melee: MeleeAttacker = $MeleeAttacker
@onready var _visual: Polygon2D = $Visual


func _enter_tree() -> void:
	($CombatBody as CombatBody).profile = profile


func _ready() -> void:
	_home = global_position
	_until_attack = attack_every_seconds
	_health.max_health = CombatDamage.tuning().number("dummy.health")
	_health.damaged.connect(func(_info: DamageInfo) -> void: _flash_left = 0.12)
	_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_flash_left -= delta
	_show_state()
	if _health.is_dead():
		_until_reset -= delta
		if _until_reset <= 0.0:
			_stand_up()
		return
	if attack_every_seconds <= 0.0:
		return
	_until_attack -= delta
	if _until_attack <= 0.0:
		_until_attack = attack_every_seconds
		_melee.attack_light()


func _on_died(_info: DamageInfo) -> void:
	_until_reset = CombatDamage.tuning().number("dummy.reset_seconds")


func _stand_up() -> void:
	global_position = _home
	_body.restore()
	_health.revive(_health.max_health)


func _show_state() -> void:
	_visual.scale = CRIPPLED_SCALE if _body.is_broken(CombatDamage.LEGS) else Vector2.ONE
	if _health.is_dead():
		_visual.color = FALLEN_COLOUR
	elif _flash_left > 0.0:
		_visual.color = HURT_COLOUR
	elif _body.is_staggered():
		_visual.color = STAGGER_COLOUR
	else:
		_visual.color = STANDING_COLOUR
