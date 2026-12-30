class_name Npc
extends CharacterBody2D
## A person the player can speak with. Walks where NpcSystem sends them, opens doors on the
## way and turns to whoever speaks to them. See docs/features/npc.md.

const DOOR_REACH: float = 26.0

@export var npc_id: StringName = &""

var def: NpcDef = null
## Combat slows people down through these.
var speed_modifiers: Array[Callable] = []

var _goal: Vector2 = Vector2.INF
var _facing: Vector2 = Vector2.INF
var _next_bark: int = 0
var _rig: ArtRig = null
var _tuning: TuningTable = Content.tuning(&"npc")

@onready var _agent: NavigationAgent2D = $Agent
@onready var _health: HealthComponent = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _interactable: Interactable = $Interactable


static func create(id: StringName) -> Npc:
	var npc: Npc = (load("res://game/npc/npc.tscn") as PackedScene).instantiate() as Npc
	npc.npc_id = id
	return npc


func _ready() -> void:
	def = Content.registry(&"npcs").get_def(npc_id) as NpcDef
	_health.max_health = def.health
	if def.essential:
		_health.modifiers.append(_spare)
	_health.died.connect(_on_died)
	_hurtbox.team = team()
	_interactable.interacted.connect(_on_interacted)
	_interactable.condition = _is_free_to_talk
	LevelBody.follow(self, _apply_level)
	_rig = ArtRig.new()
	_rig.rig_id = def.rig
	_rig.modulate = def.colour
	add_child(_rig)
	_rig.wear(def.look)


func _physics_process(delta: float) -> void:
	if _health.is_dead():
		return
	var wanted: Vector2 = _direction() * Units.m(def.walk_speed_mps) * _speed_scale()
	var change: float = Units.m(_tuning.number("acceleration_mps2")) * delta
	velocity = velocity.move_toward(wanted, change)
	_turn(delta)
	if velocity.is_zero_approx():
		return
	move_and_slide()
	if is_walking():
		_open_doors()


func team() -> StringName:
	if def.faction == &"":
		return &""
	return (Content.registry(&"factions").get_def(def.faction) as FactionDef).team


func is_walking() -> bool:
	return _goal.is_finite()


## Walks to a point on the same level. Cheap to call again with the same point.
func go_to(point: Vector2) -> void:
	if is_walking() and _goal.is_equal_approx(point):
		return
	if global_position.distance_to(point) <= Units.m(_tuning.number("arrive_m")):
		_goal = Vector2.INF
		return
	_goal = point
	_facing = Vector2.INF
	_agent.target_position = point


func stop() -> void:
	_goal = Vector2.INF


func face(point: Vector2) -> void:
	_facing = point


## Opens the conversation that fits now, or says something in passing.
func talk() -> void:
	var factions: Factions = Factions.current(get_tree())
	if def.faction != &"" and factions != null and factions.is_hostile(def.faction):
		_say(&"npc.refuses")
		return
	var opener: DialogueDef = DialogueDef.opener_of(npc_id)
	if opener != null:
		DialogueStage.current(get_tree()).open(opener.id, npc_id)
		return
	if not def.barks.is_empty():
		_say(def.barks[_next_bark % def.barks.size()])
		_next_bark += 1
	StoryEvents.bus().npc_talked.emit(npc_id)


## People rank above things. Without this, whoever stands beside a shut door keeps the player
## from opening it.
func _is_free_to_talk(actor: Node) -> bool:
	var interactor: Interactor = Interactor.of(actor)
	if interactor == null:
		return true
	var here: Vector2 = interactor.global_position
	var distance: float = here.distance_to(global_position)
	for area: Area2D in interactor.get_overlapping_areas():
		var door: MapDoor = area.get_parent() as MapDoor
		if door == null or door.is_open or not door.interactable.can_interact(actor):
			continue
		if here.distance_to(door.global_position) < distance:
			return false
	return true


func _on_interacted(actor: Node) -> void:
	face((actor as Node2D).global_position)
	talk()


func _say(text_key: StringName) -> void:
	Events.ui.subtitle_requested.emit(def.name_key, text_key, NpcRadio.reading_seconds(text_key))


func _direction() -> Vector2:
	if not is_walking():
		return Vector2.ZERO
	if global_position.distance_to(_goal) <= Units.m(_tuning.number("arrive_m")):
		stop()
		return Vector2.ZERO
	if NavigationServer2D.map_get_iteration_id(_agent.get_navigation_map()) == 0:
		return Vector2.ZERO
	var next: Vector2 = _agent.get_next_path_position()
	if _agent.is_navigation_finished():
		# As near as it gets. NpcSystem asks again, so a way that opens later is taken.
		stop()
		return Vector2.ZERO
	return global_position.direction_to(next)


func _speed_scale() -> float:
	var result: float = 1.0
	for modifier: Callable in speed_modifiers:
		result *= modifier.call() as float
	return result


func _turn(delta: float) -> void:
	var towards: Vector2 = velocity
	if _facing.is_finite() and not is_walking():
		towards = _facing - global_position
	if towards.length_squared() > 1.0:
		var step: float = deg_to_rad(_tuning.number("turn_speed_dps")) * delta
		global_rotation = rotate_toward(global_rotation, towards.angle(), step)


func _open_doors() -> void:
	for index: int in get_slide_collision_count():
		var door: MapDoor = get_slide_collision(index).get_collider() as MapDoor
		if door == null:
			continue
		# People who live here have the keys.
		if door.is_locked:
			door.unlock()
		door.open()


## The story needs them, so they can be hurt but not killed.
func _spare(info: DamageInfo) -> void:
	info.amount = minf(info.amount, _health.health - 1.0)


func _on_died(_info: DamageInfo) -> void:
	stop()
	_interactable.enabled = false
	_hurtbox.enabled = false
	collision_layer = 0
	_rig.play(&"dead")
	StoryEvents.bus().npc_died.emit(npc_id)


func _apply_level(level: Layers.Level) -> void:
	_agent.navigation_layers = Layers.nav_bit(Layers.NavKind.WALK, level)
