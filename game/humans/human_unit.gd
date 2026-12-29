class_name HumanUnit
extends CharacterBody2D
## Anything on a human side that fights: people and their machines. HumanSystem calls `advance`.

@export var def_id: StringName = &""

var def: EnemyDef = null
var traits: HumanTraits = null
var system: HumanSystem = null
var senses: HumanSenses = null
## The player harmed this side, so it fights the player whatever the faction thinks.
var is_provoked: bool = false
## Has surrendered or is running, and is no enemy to anybody any more.
var has_given_up: bool = false
var home: Vector2 = Vector2.ZERO
## Places to visit in turn, for patrols. Without any it stays around its home.
var route: PackedVector2Array = []

var _next_on_route: int = 0

@onready var health: HealthComponent = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var saveable: Saveable = $Saveable


func _ready() -> void:
	home = global_position
	senses = HumanSenses.new(self)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	add_to_group(HumanSystem.UNITS)
	# One created by loading a save gets its definition from load_state instead.
	if def_id != &"":
		apply_def()


func team() -> StringName:
	return def.team if def != null else &""


func level() -> Layers.Level:
	return LevelBody.level_of(self)


## Whether it takes part in fights at all.
func is_active() -> bool:
	return def != null and not health.is_dead() and not has_given_up


func provoke() -> void:
	is_provoked = true


## The place to go to next, or Vector2.INF without a route.
func next_on_route() -> Vector2:
	if route.is_empty():
		return Vector2.INF
	_next_on_route = (_next_on_route + 1) % route.size()
	return route[_next_on_route]


func play(sound: StringName) -> void:
	if sound != &"":
		Services.audio.play_at(sound, global_position, level())


## Moves its life forward by one physics frame.
func advance(_delta: float) -> void:
	pass


func hear(_noise: NoiseEvent, _loudness: float) -> void:
	pass


## A mate says where a foe is.
func warn(_target: Node2D, _at: Vector2) -> void:
	pass


## Whether it may sleep while the player is far away.
func is_calm() -> bool:
	return senses.awareness <= 0.0


func apply_def() -> void:
	def = Content.enemies.get_def(def_id) as EnemyDef
	traits = HumanTraits.of(def)
	health.max_health = def.health
	health.health = def.health
	hurtbox.team = def.team
	var emitter: NoiseEmitter = NoiseEmitter.of(self)
	if emitter != null:
		emitter.team = def.team
	# Shapes are shared between instances of a scene, so each body gets its own.
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(def.radius_m)
	($Shape as CollisionShape2D).shape = circle
	($Hurtbox/Shape as CollisionShape2D).shape = circle


func save_state() -> Dictionary:
	return {
		"def": String(def_id),
		"health": health.health,
		"position": [global_position.x, global_position.y],
		# The engine keeps the sine and cosine, which return a slightly different angle.
		"rotation": snappedf(global_rotation, 0.0001),
		"home": [home.x, home.y],
		"provoked": is_provoked,
	}


## A fight is not saved. It is calm again where it stood, which is kinder to the player.
func load_state(data: Dictionary) -> void:
	def_id = StringName(data["def"] as String)
	apply_def()
	health.health = data["health"] as float
	global_position = _to_vector(data["position"] as Array)
	global_rotation = data["rotation"] as float
	home = _to_vector(data["home"] as Array)
	is_provoked = data["provoked"] as bool
	senses.forget()


func _on_damaged(info: DamageInfo) -> void:
	play(def.sound_hurt)
	if not is_instance_valid(info.source) or not info.source is Node2D or info.team == def.team:
		return
	if info.source.is_in_group(Groups.PLAYER):
		system.provoke_side(self)
	if not health.is_dead() and system.is_foe(self, info.source as Node2D):
		senses.alert_to(info.source as Node2D)


func _on_died(_info: DamageInfo) -> void:
	play(def.sound_death)
	hurtbox.enabled = false
	($Shape as CollisionShape2D).set_deferred(&"disabled", true)
	remove_from_group(Groups.HUMAN)
	saveable.mark_destroyed()


func _to_vector(pair: Array) -> Vector2:
	return Vector2(pair[0] as float, pair[1] as float)


## Whether something about a place hides everybody there from it, whatever its eyes say.
func is_blind_to(_place: Vector2) -> bool:
	return false
