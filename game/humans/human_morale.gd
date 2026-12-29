class_name HumanMorale
extends RefCounted
## When somebody has had enough: surrender to the player, or run from anybody. Whoever gives up
## is no foe to anybody any more, but the infected do not care.

## The others of its squad are dead.
var is_alone: bool = false

var _body: Human = null
var _was_spared: bool = false
var _threat: Node2D = null
var _timer: float = 0.0
var _until_choice: float = 0.0
var _tuning: TuningTable = Content.tuning(&"humans")


func _init(body: Human) -> void:
	_body = body


## Called after harm. Returns true when it gave up.
func check(threat: Node2D) -> bool:
	if _body.has_given_up or _body.health.is_dead():
		return false
	var limit: float = _body.traits.break_share
	if is_alone:
		limit *= _tuning.number("morale.alone_factor")
	if _body.health.health / _body.health.max_health > limit:
		return false
	var is_player: bool = threat != null and threat.is_in_group(Groups.PLAYER)
	var is_near: bool = (
		is_player and _gap_to(threat) <= Units.m(_tuning.number("morale.surrender_m"))
	)
	if is_near and Rng.stream(&"humans").randf() < _body.traits.surrender_chance:
		surrender(threat)
	else:
		flee(threat)
	return true


func surrender(to: Node2D) -> void:
	_threat = to
	_timer = 0.0
	_give_up(Human.State.SURRENDER, &"surrender")
	_body.rig.hold(&"hand_r", &"")
	HumanDrops.let_go(_body)
	_body.mover.stop()
	_body.mover.face(to.global_position)
	_body.mercy.enabled = true
	if not _body.mercy.interacted.is_connected(_on_spared):
		_body.mercy.interacted.connect(_on_spared)


func flee(from: Node2D) -> void:
	_threat = from
	_timer = 0.0
	_until_choice = 0.0
	_body.mercy.enabled = false
	_give_up(Human.State.FLEE, &"flee")


## Kneels until the player leaves, loses patience, or infected come.
func think_surrender(delta: float) -> void:
	_timer += delta
	if not is_instance_valid(_threat):
		flee(null)
		return
	_body.mover.face(_threat.global_position)
	var infected: Node2D = _nearest_infected(_tuning.number("morale.infected_near_m"))
	if infected != null:
		flee(infected)
	elif (
		_timer > _tuning.number("morale.kneel_s")
		or _gap_to(_threat) > Units.m(_tuning.number("morale.leave_m"))
	):
		flee(_threat)


## Runs from place to place, away from the threat, until it is gone for good.
func think_flee(delta: float) -> void:
	_timer += delta
	_until_choice -= delta
	var infected: Node2D = _nearest_infected(_tuning.number("morale.run_m"))
	if infected != null:
		_threat = infected
	var player: Node2D = _body.get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null or _is_out_of_reach(player):
		_body.saveable.mark_destroyed()
		_body.queue_free()
		return
	if not is_instance_valid(_threat):
		_threat = player
	if _threat == player and _wants_mercy():
		surrender(player)
		return
	if _until_choice <= 0.0 or not _body.mover.moving:
		_until_choice = 2.0
		var away: Vector2 = _way_out(_threat.global_position)
		if away.is_finite():
			_body.mover.go_to(away, _body.def.chase_speed_mps)


## Those who ran keep their weapon, so the player who corners them may still get a surrender.
func _wants_mercy() -> bool:
	return (
		not _body.mercy.enabled
		and _body.traits.surrender_chance > 0.0
		and _timer > 1.0
		and not _was_spared
		and _gap_to(_threat) < Units.m(_tuning.number("morale.cornered_m"))
	)


func _give_up(state: Human.State, line: StringName) -> void:
	_body.has_given_up = true
	_body.attacker.cancel()
	_body.set_state(state)
	_body.say(line)
	_body.play(StringName("sfx.humans.%s" % line))


func _on_spared(_actor: Node) -> void:
	_was_spared = true
	_body.say(&"spared")
	var faction: StringName = Factions.of_team(_body.team())
	var factions: Factions = Factions.current(_body.get_tree())
	if faction != &"" and factions != null:
		factions.change(faction, _tuning.integer("morale.mercy_reputation"))
	flee(_threat)


func _is_out_of_reach(player: Node2D) -> bool:
	if _gap_to(player) < Units.m(_tuning.number("morale.gone_m")):
		return false
	var senses: SensesSystem = SensesSystem.current(_body.get_tree())
	return senses == null or not senses.player_sees(_body)


func _way_out(from: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var most: float = -INF
	var reach: float = Units.m(_tuning.number("morale.run_m"))
	for index: int in 12:
		var way: Vector2 = Vector2.from_angle(TAU * index / 12.0)
		var place: Vector2 = _body.global_position + way * reach
		if HumanTactics.way_to(_body, place).is_empty():
			continue
		# Not past the one it runs from.
		var gain: float = place.distance_to(from)
		if gain > most:
			most = gain
			best = place
	return best


func _nearest_infected(within_m: float) -> Node2D:
	var best: Node2D = null
	var least: float = Units.m(within_m)
	for node: Node in _body.get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.state == Infected.State.DORMANT:
			continue
		if LevelBody.level_of(infected) == _body.level() and _gap_to(infected) < least:
			best = infected
			least = _gap_to(infected)
	return best


func _gap_to(other: Node2D) -> float:
	return _body.global_position.distance_to(other.global_position)
