class_name CompanionBrain
extends Node
## Moves one companion: after the player, to a hiding place, home, and about the house. A child
## of the Npc, whose own legs, doors and conversations it uses.

const NAME: StringName = &"CompanionBrain"
const SHOVE: StringName = &"shove"
const CROUCH: StringName = &"crouch"
const TEAM: StringName = &"player"

var state: CompanionState = null
var system: CompanionSystem = null
var npc: Npc = null

## The climb, leap or ride under way, or null.
var _move: TraversalMove = null
var _move_time: float = 0.0
## They start from where they stand, which is a step beside where the player did.
var _move_from: Vector2 = Vector2.ZERO
var _is_landing: bool = false
## The next move of the trail to repeat, and the trail it belongs to.
var _next: int = 0
var _epoch: int = -1

var _pace: float = 1.0
var _is_sneaking: bool = false
var _until_plan: float = 0.0
var _until_look: float = 0.0
var _last_at: Vector2 = Vector2.ZERO
var _stuck_seconds: float = 0.0
var _wants_to_move: bool = false
var _hiding_at: Vector2 = Vector2.INF
var _rest: float = 0.0
## A door they opened, which they shut again behind them.
var _door: MapDoor = null
var _rig: ArtRig = null
var _health: HealthComponent = null
var _hurtbox: Hurtbox = null
var _talk: Interactable = null
var _help: Interactable = null
var _is_dying: bool = false
var _chores: CompanionChores = null
var _tuning: TuningTable = Content.tuning(&"companions")


func _init(companion: CompanionState = null, companions: CompanionSystem = null) -> void:
	name = NAME
	state = companion
	system = companions


## Null for everything that is no companion.
static func of(body: Node) -> CompanionBrain:
	return body.get_node_or_null(NodePath(NAME)) as CompanionBrain


func _ready() -> void:
	npc = get_parent() as Npc
	# The Npc makes its rig when it is ready, which is after its children.
	_set_up.call_deferred()


func _set_up() -> void:
	if _rig != null or not is_inside_tree():
		return
	for child: Node in npc.get_children():
		if child is ArtRig:
			_rig = child as ArtRig
	_health = HealthComponent.of(npc)
	_hurtbox = npc.get_node("Hurtbox") as Hurtbox
	_talk = npc.get_node("Interactable") as Interactable
	_hurtbox.team = TEAM
	_health.modifiers.append(_stay_alive)
	npc.speed_modifiers.append(func() -> float: return _pace / npc.def.walk_speed_mps)
	_chores = CompanionChores.new(self)
	Events.world.door_changed.connect(_on_door_changed)
	_last_at = npc.global_position
	begin_order()
	if state.is_down():
		_lie_down()


func _physics_process(delta: float) -> void:
	if _rig == null or state.is_dead or system.player_body() == null:
		return
	if _move != null:
		_advance(delta)
		return
	if state.is_down():
		_bleed(delta)
		return
	_shut_door()
	_defend(delta)
	match state.order:
		CompanionState.FOLLOW:
			_follow(delta)
		CompanionState.WAIT:
			_stay(state.position)
		CompanionState.HIDE:
			_hide()
		CompanionState.HOME:
			_go_home(delta)
	_watch_progress(delta)


# --- For others


## On a ladder, over a gap or on a cable.
func is_moving() -> bool:
	return _move != null


func is_hidden() -> bool:
	return _is_sneaking and not _wants_to_move and state.order != CompanionState.FOLLOW


## Where to put them after loading: never in the air.
func footing() -> Vector2:
	# Someone who waits belongs where they were told to, not where a crowd pushed them.
	if state.order == CompanionState.WAIT and state.position != Vector2.ZERO and _move == null:
		return state.position
	if state.order == CompanionState.HOME and state.is_safe and state.home_spot.is_finite():
		return state.home_spot
	return footing_now()


func footing_level() -> Layers.Level:
	return _move.level_from if _move != null else LevelBody.level_of(npc)


## Starts on what the state says now.
func begin_order() -> void:
	_until_plan = 0.0
	_stuck_seconds = 0.0
	_hiding_at = Vector2.INF
	if npc == null:
		return
	npc.stop()
	_wants_to_move = false
	if state.order == CompanionState.WAIT:
		state.position = footing_now()
	# The player reaches for other things first while somebody is always beside them.
	if _talk != null:
		_talk.rank = -1 if state.order != CompanionState.STRANDED else 1
	_sneak(false)


func footing_now() -> Vector2:
	return _move.from if _move != null else npc.global_position


## Whether this infected has a reason to go for them.
func is_prey_of(infected: Infected) -> bool:
	if state.order == CompanionState.STRANDED or state.is_down() or state.is_dead or is_moving():
		return false
	var distance: float = Units.to_metres(infected.global_position.distance_to(npc.global_position))
	if is_hidden():
		return distance <= _tuning.number("hide.felt_m")
	if infected.state in [Infected.State.CHASE, Infected.State.ATTACK]:
		return true
	return not _is_sneaking and distance <= _tuning.number("notice_m")


## The ground went away under a follower, such as when the player has left a den.
func catch_up_now() -> void:
	var player: Node2D = system.player_body()
	var level: Layers.Level = LevelBody.level_of(player)
	var last: TraversalMove = system.trail.move(system.trail.end() - 1)
	var at: Vector2 = Vector2.INF
	if last != null and last.level_to == level:
		if last.to.distance_to(player.global_position) < Units.m(8.0):
			# Out of the same stairs, a moment later.
			at = last.to
	if not at.is_finite():
		var beside: float = _tuning.number("catch_up.beside_m")
		at = CompanionSpots.beside(player, player.global_position, level, beside)
	_appear(at, level, system.trail.end())


# --- Walking, for the chores too


## Walks to a point on this level. `mps` is how fast.
func walk(at: Vector2, mps: float) -> void:
	_pace = mps
	_wants_to_move = true
	npc.go_to(at)
	if not npc.is_walking():
		_wants_to_move = false


func stop() -> void:
	_wants_to_move = false
	npc.stop()


func is_at(point: Vector2, within_m: float) -> bool:
	return npc.global_position.distance_to(point) <= Units.m(within_m)


func sneak(on: bool) -> void:
	_sneak(on)


func play_work(seconds: float) -> void:
	_rig.play(SHOVE, seconds)


# --- Following


func _follow(delta: float) -> void:
	_until_plan -= delta
	if _until_plan > 0.0:
		return
	_until_plan = _tuning.number("follow.plan_seconds")
	var player: Node2D = system.player_body()
	var trail: CompanionTrail = system.trail
	if _epoch != trail.epoch or (_next < trail.end() and trail.move(_next) == null):
		_begin_trail(player)
		return
	var traversal: TraversalComponent = TraversalComponent.of(player)
	if traversal != null and traversal.is_moving():
		return
	if _can_walk_to(player):
		_next = trail.end()
		_keep_up_with(player)
		return
	var step: TraversalMove = trail.move(_next)
	if step == null:
		# No way that either of them knows. Being stuck will end this.
		walk(player.global_position, _speed_for(player))
		_wants_to_move = true
	elif step.level_from != LevelBody.level_of(npc):
		_next += 1
		_until_plan = 0.0
	elif is_at(step.from, _tuning.number("follow.step_reach_m")):
		_perform(step)
	else:
		walk(step.from, maxf(_speed_for(player), _tuning.number("follow.jog_mps")))
		_wants_to_move = true


## A new trail: the player was taken somewhere, or this body has only just come into play.
func _begin_trail(player: Node2D) -> void:
	var is_first: bool = _epoch < 0
	_epoch = system.trail.epoch
	_next = system.trail.end()
	if is_first and _can_walk_to(player):
		return
	var level: Layers.Level = LevelBody.level_of(player)
	var beside: float = _tuning.number("catch_up.beside_m")
	var at: Vector2 = CompanionSpots.beside(player, player.global_position, level, beside)
	_appear(at, level, _next)


## On foot, and not much further than by repeating what the player did.
func _can_walk_to(player: Node2D) -> bool:
	var level: Layers.Level = LevelBody.level_of(npc)
	if level != LevelBody.level_of(player):
		return false
	var here: Vector2 = npc.global_position
	var there: Vector2 = player.global_position
	var length: float = CompanionSpots.walk_length(npc, here, there, level)
	if _next >= system.trail.end():
		return length < INF
	var direct: float = here.distance_to(there)
	var slack: float = Units.m(_tuning.number("follow.detour_m"))
	return length <= direct * _tuning.number("follow.detour_factor") + slack


func _keep_up_with(player: Node2D) -> void:
	var place: int = maxi(system.followers().find(state), 0)
	var near: float = _tuning.number("follow.near_m") + place * _tuning.number("follow.spread_m")
	var gap: float = Units.to_metres(npc.global_position.distance_to(player.global_position))
	var crouch: StealthCrouch = StealthCrouch.of(player)
	_sneak(crouch != null and crouch.is_sneaking)
	var level: Layers.Level = LevelBody.level_of(npc)
	if gap <= near and SightQuery.is_clear(npc, npc.global_position, player.global_position, level):
		if gap < _tuning.number("follow.apart_m"):
			_step_aside(player)
		else:
			stop()
	elif _wants_to_move or gap > near + _tuning.number("follow.slack_m"):
		walk(player.global_position, _speed_for(player))


## Never on the same spot as the player, such as right after loading a save.
func _step_aside(player: Node2D) -> void:
	var beside: float = _tuning.number("catch_up.beside_m")
	var level: Layers.Level = LevelBody.level_of(npc)
	walk(
		CompanionSpots.beside(player, player.global_position, level, beside, npc),
		_tuning.number("follow.walk_mps")
	)


func _speed_for(player: Node2D) -> float:
	var gap: float = Units.to_metres(npc.global_position.distance_to(player.global_position))
	if _is_sneaking and gap < _tuning.number("follow.run_from_m"):
		return _tuning.number("follow.sneak_mps")
	if gap > _tuning.number("follow.run_from_m"):
		return _tuning.number("follow.run_mps")
	var is_near: bool = gap <= _tuning.number("follow.jog_from_m")
	return _tuning.number("follow.walk_mps" if is_near else "follow.jog_mps")


# --- Repeating a move


func _perform(step: TraversalMove) -> void:
	npc.stop()
	npc.velocity = Vector2.ZERO
	npc.collision_mask = 0
	_wants_to_move = false
	_move = step
	_move_time = 0.0
	_move_from = npc.global_position
	_is_landing = false
	if not npc.activity.cross(step.kind, 0.):
		_rig.play(SHOVE, step.seconds)
	if step.from.distance_to(step.to) > 1.0:
		npc.global_rotation = step.direction().angle()


func _advance(delta: float) -> void:
	if _is_landing:
		return
	_move_time += delta
	var share: float = minf(_move_time / maxf(_move.seconds, 0.05), 1.0)
	npc.activity.cross(_move.kind, share)
	# Through a hatch or a door to another place there is nothing to see in between.
	if not _move.changes_level() or not CompanionTrail.is_far(_move):
		npc.global_position = _move_from.lerp(_move.to, share)
	_rig.scale = Vector2.ONE * (1.0 + 0.15 * sin(share * PI))
	if share < 1.0:
		return
	_is_landing = true
	# They leave and enter the tree, which must not happen in the middle of a frame.
	_land.call_deferred()


func _land() -> void:
	var step: TraversalMove = _move
	if step.changes_level():
		WorldRoot.current(get_tree()).change_level(npc, step.level_to)
	npc.global_position = step.to
	_end_move()
	_next += 1


func _end_move() -> void:
	npc.activity.cross(&"", 0.)
	_move = null
	_is_landing = false
	_until_plan = 0.0
	_stuck_seconds = 0.0
	_rig.scale = Vector2.ONE
	var body: LevelBody = LevelBody.of(npc)
	npc.collision_mask = Layers.mask(body.collides_with, body.level)


# --- Never left behind


func _watch_progress(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = 1.0
		var moved: bool = npc.global_position.distance_to(_last_at) > Units.m(0.4)
		_last_at = npc.global_position
		_stuck_seconds = _stuck_seconds + 1.0 if _wants_to_move and not moved else 0.0
	if state.order != CompanionState.FOLLOW or _move != null:
		return
	var player: Node2D = system.player_body()
	var gap: float = npc.global_position.distance_to(player.global_position)
	if _stuck_seconds >= _tuning.number("catch_up.give_up_seconds"):
		catch_up_now()
	elif (
		gap > Units.m(_tuning.number("catch_up.far_m"))
		or _stuck_seconds >= _tuning.number("catch_up.stuck_seconds")
	):
		_catch_up_unseen(player)


## Takes a later part of the way, behind the player and out of their sight.
func _catch_up_unseen(player: Node2D) -> void:
	var there: Vector2 = player.global_position
	var level: Layers.Level = LevelBody.level_of(player)
	if _is_seen(npc.global_position, LevelBody.level_of(npc), player):
		return
	var marks: Array[CompanionTrail.Footprint] = system.trail.footprints
	for index: int in range(marks.size() - 1, -1, -1):
		var footprint: CompanionTrail.Footprint = marks[index]
		if footprint.level != level or footprint.next_move < _next:
			continue
		if footprint.at.distance_to(there) >= npc.global_position.distance_to(there):
			if LevelBody.level_of(npc) == level:
				continue
		if not _is_seen(footprint.at, level, player):
			_appear(footprint.at, level, footprint.next_move)
			return


func _is_seen(at: Vector2, level: Layers.Level, player: Node2D) -> bool:
	if at.distance_to(player.global_position) > Units.m(_tuning.number("catch_up.unseen_m")):
		return false
	if level != LevelBody.level_of(player):
		return LevelBody.level_of(player) == Layers.Level.ROOF
	return SightQuery.is_clear(npc, player.global_position, at, level)


func _appear(at: Vector2, level: Layers.Level, next: int) -> void:
	if _move != null:
		_end_move()
	npc.stop()
	_epoch = system.trail.epoch
	_next = next
	_stuck_seconds = 0.0
	_until_plan = 0.0
	system.put.call_deferred(state, at, level)


# --- Waiting, hiding and home


func _stay(at: Vector2) -> void:
	if not is_at(at, _tuning.number("wait.back_m")):
		walk(at, _tuning.number("follow.walk_mps"))
	elif not npc.is_walking():
		_wants_to_move = false


func _hide() -> void:
	if not _hiding_at.is_finite():
		_hiding_at = CompanionSpots.hiding_place(npc)
	if is_at(_hiding_at, 0.6) or (_stuck_seconds >= 2.0 and not _is_sneaking):
		_hiding_at = npc.global_position
		stop()
		_sneak(true)
	elif not _is_sneaking:
		walk(_hiding_at, _tuning.number("follow.jog_mps"))


func _go_home(delta: float) -> void:
	var home: CompanionHousehold = system.household
	if home.covers(npc.global_position, LevelBody.level_of(npc)):
		if not state.is_safe:
			system.note_safe(state)
		_chores.work(delta)
		return
	var player: Node2D = system.player_body()
	if not _is_seen(npc.global_position, LevelBody.level_of(npc), player):
		system.leave_for_home.call_deferred(state)
		return
	_until_plan -= delta
	if _until_plan > 0.0 or not home.exists():
		return
	_until_plan = 1.0
	var goal: Vector2 = home.state().bounds.get_center()
	if home.region() != system.region_now():
		goal = (
			npc.global_position + player.global_position.direction_to(npc.global_position) * 400.0
		)
	walk(goal, _tuning.number("follow.walk_mps"))


func _sneak(on: bool) -> void:
	_is_sneaking = on
	if _rig != null:
		_rig.set_stance(CROUCH if on else &"")


# --- Doors


func _on_door_changed(door: Node, is_open: bool) -> void:
	var opened: MapDoor = door as MapDoor
	if not is_open or opened == null or opened.is_broken or not npc.is_walking():
		return
	var player: Node2D = system.player_body()
	var reach: float = Units.m(1.4)
	if player != null and player.global_position.distance_to(opened.global_position) > reach:
		if npc.global_position.distance_to(opened.global_position) < reach:
			_door = opened


## Whoever leaves a door open at night has not lived here long.
func _shut_door() -> void:
	if _door == null:
		return
	if not is_instance_valid(_door) or not _door.is_open:
		_door = null
	elif not is_at(_door.global_position, 1.5):
		var player: Vector2 = system.player_body().global_position
		if player.distance_to(_door.global_position) > Units.m(1.5):
			_door.close()
		_door = null


# --- Wounds


## Pushes away what is already upon them. They never look for a fight.
func _defend(delta: float) -> void:
	_rest -= delta
	if _rest > 0.0 or is_hidden() or state.order == CompanionState.STRANDED:
		return
	var level: Layers.Level = LevelBody.level_of(npc)
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or LevelBody.level_of(infected) != level:
			continue
		if infected.state not in [Infected.State.CHASE, Infected.State.ATTACK]:
			continue
		if not is_at(infected.global_position, _tuning.number("defend.reach_m")):
			continue
		_rest = _tuning.number("defend.rest_seconds")
		var hit: DamageInfo = DamageInfo.create(
			_tuning.number("defend.damage"), DamageInfo.BLUNT, npc, TEAM
		)
		hit.level = level
		hit.position = infected.global_position
		hit.direction = npc.global_position.direction_to(infected.global_position)
		hit.stagger = _tuning.number("defend.stagger")
		hit.knockback = _tuning.number("defend.knockback")
		npc.face(infected.global_position)
		_rig.play(&"attack_light")
		HealthComponent.of(infected).apply_damage(hit)
		return


## A hit that would kill brings them down instead.
func _stay_alive(info: DamageInfo) -> void:
	if _is_dying:
		return
	if state.order == CompanionState.STRANDED or state.is_down():
		info.amount = 0.0
	elif info.amount >= _health.health - 1.0:
		info.amount = maxf(_health.health - 1.0, 0.0)
		_go_down.call_deferred()


func _go_down() -> void:
	if state.is_down() or state.is_dead:
		return
	if _move != null:
		_end_move()
	system.note_down(state)
	_lie_down()


func _lie_down() -> void:
	stop()
	npc.velocity = Vector2.ZERO
	_rig.play(&"dead")
	_talk.enabled = false
	_hurtbox.enabled = false
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and infected.perception != null and infected.perception.target == npc:
			infected.perception.forget()
	_help = Interactable.new()
	_help.prompt_key = &"companions.help_up"
	_help.hold_seconds = _tuning.number("down.help_seconds")
	_help.rank = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = Units.m(0.8)
	shape.shape = circle
	_help.add_child(shape)
	_help.interacted.connect(func(_actor: Node) -> void: get_up())
	npc.add_child(_help)


func get_up() -> void:
	if not state.is_down():
		return
	state.down_left = 0.0
	_health.revive(_health.max_health * _tuning.number("down.health_share"))
	_rig.release()
	_talk.enabled = true
	_hurtbox.enabled = true
	_help.queue_free()
	_help = null
	begin_order()
	CompanionEvents.bus().got_up.emit(state.def.npc)


func _bleed(delta: float) -> void:
	state.down_left -= delta
	if state.down_left > 0.0:
		return
	_is_dying = true
	_help.queue_free()
	_help = null
	system.note_death(state)
	_health.apply_damage(DamageInfo.create(_health.max_health * 10.0, DamageInfo.BLUNT))
