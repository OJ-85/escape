class_name NightIntruder
extends Node
## Takes one infected through a bare window of a hideout: it walks there, breaks the glass and
## climbs in. No path leads through a window, so it follows this order instead of its own mind.
## Boards end it at any time. A blow makes it let go, and half way through that throws it back.

enum Step { APPROACH, SMASH, CLIMB }

const NAME: StringName = &"NightIntruder"
const GROUP: StringName = &"night_intruder"

var window: MapWindow = null
var step: Step = Step.APPROACH

var _body: Infected = null
var _outside: Vector2 = Vector2.ZERO
var _inside: Vector2 = Vector2.ZERO
var _seconds: float = 0.0
var _tuning: TuningTable = Content.tuning(&"director")


## Whether this one goes for windows at all. The same ones do on every look.
static func is_one(infected: Infected) -> bool:
	if not infected.def.has_tag(&"common"):
		return false
	var share: float = Content.tuning(&"director").number("windows.share")
	return absi(hash(infected.save_id())) % 100 < roundi(share * 100.0)


static func of(infected: Infected) -> NightIntruder:
	return infected.get_node_or_null(NodePath(NAME)) as NightIntruder


## Gives the order. `room` is the inside of the building without its outer walls.
static func send(infected: Infected, through: MapWindow, room: Rect2) -> void:
	var intruder: NightIntruder = NightIntruder.new()
	intruder.name = NAME
	intruder.window = through
	intruder._body = infected
	var at: Vector2 = through.global_position
	var way_in: Vector2 = at.direction_to(at.clamp(room.position, room.end))
	var gap: float = Units.m(Content.tuning(&"director").number("windows.stand_m"))
	intruder._outside = through.global_position - way_in * gap
	intruder._inside = through.global_position + way_in * gap
	infected.add_child(intruder)


func _ready() -> void:
	add_to_group(GROUP)
	_body.has_hands_full = true
	_body.mover.go_to(_outside, _body.def.chase_speed_mps)
	HealthComponent.of(_body).damaged.connect(_on_damaged)


func _exit_tree() -> void:
	_body.has_hands_full = false


func _physics_process(delta: float) -> void:
	_seconds += delta
	if not _may_go_on():
		_let_go()
		return
	match step:
		Step.APPROACH:
			_approach()
		Step.SMASH:
			_body.mover.face(window.global_position)
			if window.is_smashed or _seconds >= _tuning.number("windows.smash_seconds"):
				if not window.is_smashed:
					window.smash()
					Events.ui.toast_requested.emit(&"director.window.broken", {})
				_go_to(Step.CLIMB)
		Step.CLIMB:
			var share: float = minf(_seconds / _tuning.number("windows.climb_seconds"), 1.0)
			_body.velocity = Vector2.ZERO
			_body.global_position = _outside.lerp(_inside, share)
			if share >= 1.0:
				_arrive()


## Whether the window is still there to go through.
func _may_go_on() -> bool:
	if _body.state in [Infected.State.DEAD, Infected.State.STAGGER]:
		return false
	return is_instance_valid(window) and window.is_inside_tree() and not is_boarded(window)


static func is_boarded(which: MapWindow) -> bool:
	for node: Node in which.get_tree().get_nodes_in_group(HideoutBarricade.GROUP):
		var place: HideoutBarricade = node as HideoutBarricade
		if place.host == which:
			return place.is_built
	return false


func _approach() -> void:
	if _body.global_position.distance_to(_outside) <= Units.m(_tuning.number("windows.reach_m")):
		_body.mover.stop()
		_go_to(Step.SMASH)
	elif _seconds > _tuning.number("windows.approach_seconds"):
		_let_go()
	elif not _body.mover.moving:
		_body.mover.go_to(_outside, _body.def.chase_speed_mps)
	elif _sees_prey_outside():
		_let_go()


## Whoever steps out to meet it is easier to get than a window.
func _sees_prey_outside() -> bool:
	_body.perception.look(get_physics_process_delta_time())
	var prey: Node2D = _body.perception.valid_target()
	if prey == null or not _body.perception.sees_target:
		return false
	var home: Node2D = NightSiege.home_at(get_tree(), prey.global_position)
	return home == null or not NightSiege.is_part_of(home, prey.global_position)


func _go_to(next: Step) -> void:
	step = next
	_seconds = 0.0
	if next == Step.SMASH:
		_body.play(_body.def.sound_attack)


func _arrive() -> void:
	_body.home = _inside
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player != null and _body.system.may_target(_body, player):
		_body.perception.alert_to(player)
		_body.set_state(Infected.State.CHASE)
	queue_free()


func _let_go() -> void:
	if step == Step.CLIMB:
		_body.global_position = _outside
	_body.mover.stop()
	set_physics_process(false)
	# Its name is free at once, so that a new order can follow.
	name = &"Done"
	queue_free()


func _on_damaged(info: DamageInfo) -> void:
	if info.amount > 0.0 and is_physics_processing():
		_let_go.call_deferred()
