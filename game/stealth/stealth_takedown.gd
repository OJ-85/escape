class_name StealthTakedown
extends Node2D
## Kills somebody who does not know the player is there: from behind with the interact button,
## or by dropping on them from a roof. Attached through the `player` slot.

signal finished(victim: Node2D)
signal interrupted

const CRAWLER := preload("res://game/infected/types/crawler/crawler_behaviour.gd")
const KEY: StringName = &"stealth_takedown"
const LOCK: StringName = &"stealth_takedown"
const WITS: StringName = &"wits"
## Goes before a door or a crate that is also in reach.
const RANK: int = 10
const OFFER_RADIUS: float = 8.0

var _player: PlayerController = null
var _offer: Interactable = Interactable.new()
## Whom the button would take down now.
var _candidate: StealthWatcher = null
## Whom the player holds.
var _victim: StealthWatcher = null
var _left: float = 0.0
## Somebody broke the fall that is just being worked out.
var _is_cushioned: bool = false
var _tuning: TuningTable = Content.tuning(&"stealth")
var _hero: ArtRig
var _span: float
var _first: StringName
var _second: StringName
var _fall: StealthWatcher
var _air_time: float
var _grabs: Array[Infected] = []
var _biting: InfectedCrawlerRig
var _bite_time: float
var _pair := Contact.new()


static func of(node: Node) -> StealthTakedown:
	return Components.find(node, KEY) as StealthTakedown


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _init() -> void:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = OFFER_RADIUS
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	_offer.add_child(shape)
	_offer.prompt_key = &"stealth.takedown"
	_offer.rank = RANK
	_offer.enabled = false
	add_child(_offer)


func _ready() -> void:
	_player = Components.entity_of(self) as PlayerController
	if _player == null:
		set_physics_process(false)
		return
	_offer.interacted.connect(func(_actor: Node) -> void: _begin())
	var health: HealthComponent = HealthComponent.of(_player)
	health.modifiers.append(_soften_fall)
	health.damaged.connect(func(_info: DamageInfo) -> void: _interrupt())
	CombatBody.of(_player).staggered.connect(func(_seconds: float) -> void: _interrupt())
	TraversalComponent.of(_player).finished.connect(_on_move_finished)
	TraversalComponent.of(_player).started.connect(_on_move_started)
	Events.combat.attack_started.connect(_watch_grab)
	_hero = _player.get_node("Visual") as ArtRig
	# Draw after the rigs. Physics order and collision bodies stay untouched.
	process_priority = 10


func is_busy() -> bool:
	return _victim != null


## Whether this one can be killed unawares at all, wherever the player stands.
func is_unaware(watcher: StealthWatcher) -> bool:
	for tag: StringName in watcher.def().tags:
		if String(tag) in (_tuning.table("takedown")["never"] as Array):
			return false
	return (
		watcher.is_living()
		and not watcher.is_hunting()
		and watcher.awareness() < _tuning.number("takedown.awareness")
	)


func _physics_process(delta: float) -> void:
	_is_cushioned = false
	if _fall != null:
		_air_time += delta
	if _victim != null:
		_hold(delta)
		return
	_candidate = _find_candidate() if _player.has_control() else null
	_offer.enabled = _candidate != null
	if _candidate != null:
		_offer.global_position = _candidate.body.global_position


func _find_candidate() -> StealthWatcher:
	var best: StealthWatcher = null
	var best_distance: float = Units.m(_tuning.number("takedown.reach_m"))
	for watcher: StealthWatcher in _enemies(
		_player.global_position, best_distance, LevelBody.level_of(_player)
	):
		var distance: float = _player.global_position.distance_to(watcher.body.global_position)
		if distance <= best_distance and _can_grab(watcher):
			best = watcher
			best_distance = distance
	return best


func _can_grab(watcher: StealthWatcher) -> bool:
	if not is_unaware(watcher):
		return false
	var at: Vector2 = _player.global_position
	var to: Vector2 = watcher.body.global_position
	var turned: float = absf(angle_difference(_player.global_rotation, at.angle_to_point(to)))
	if turned > deg_to_rad(_tuning.number("takedown.aim_degrees")) / 2.0:
		return false
	var off_back: float = absf(
		angle_difference(watcher.body.global_rotation + PI, to.angle_to_point(at))
	)
	var is_behind: bool = off_back <= deg_to_rad(_tuning.number("takedown.back_degrees")) / 2.0
	if not is_behind and not watcher.is_asleep():
		return false
	return SightQuery.is_clear(_player, at, to, LevelBody.level_of(_player))


## Enemies around a place that a hand could reach. Some, such as a lurker on its ceiling, cannot
## be. The distance comes first, because a horde is mostly far away.
func _enemies(near: Vector2, reach: float, level: Layers.Level) -> Array[StealthWatcher]:
	var result: Array[StealthWatcher] = []
	var system: StealthSystem = StealthSystem.current(get_tree())
	if system == null:
		return result
	for watcher: StealthWatcher in system.watchers():
		if (
			is_instance_valid(watcher.body)
			and watcher.body.global_position.distance_squared_to(near) <= reach * reach
			and not watcher.body.is_queued_for_deletion()
			and watcher.is_active()
			and watcher.is_enemy()
			and LevelBody.level_of(watcher.body) == level
			and _hurtbox_of(watcher).enabled
		):
			result.append(watcher)
	return result


# --- From behind


func _begin() -> void:
	if _candidate == null or _victim != null or not is_instance_valid(_candidate.body):
		return
	_victim = _candidate
	var quickness: float = MeleeAttacker.of(_player).moveset.trait_number("takedown_seconds", 1.0)
	_left = _tuning.number("takedown.seconds") * quickness
	_offer.enabled = false
	_player.set_control_lock(LOCK, true)
	_player.velocity = Vector2.ZERO
	_player.look_at(_victim.body.global_position)
	_span = _left
	var kind := MeleeAttacker.of(_player).moveset.type
	_first = &"takedown" if kind in [DamageInfo.SLASH, DamageInfo.PIERCE] else &"takedown_blunt"
	_second = &"taken_behind"
	if _victim.is_asleep():
		_first = &"takedown_sleeper"
		_second = &"taken_sleeper"
	_victim.be_seized(_left + _tuning.number("takedown.slack_seconds"))
	Events.combat.attack_started.emit(_player, &"takedown")


func _hold(delta: float) -> void:
	if not is_instance_valid(_victim.body) or not _victim.is_active():
		_let_go()
		interrupted.emit()
		return
	_left -= delta
	if _left > 0.0:
		return
	var victim: StealthWatcher = _victim
	_let_go()
	_kill(victim)
	NoiseEmitter.of(_player).emit_noise(&"noise.stealth.takedown")
	finished.emit(victim.body)


## Pain makes the player let go, and then the victim knows.
func _interrupt() -> void:
	if _victim == null:
		return
	var victim: StealthWatcher = _victim
	_let_go()
	if is_instance_valid(victim.body) and victim.is_active():
		victim.alert_to(_player)
	interrupted.emit()


func _let_go() -> void:
	_pair.clear()
	_victim = null
	_player.set_control_lock(LOCK, false)


# --- From above


func _on_move_started(move: TraversalMove) -> void:
	_air_time = 0.
	_fall = _below(move) if move.kind == TraversalMove.DROP else null
	if _fall != null and not is_unaware(_fall):
		_fall = null


func _below(move: TraversalMove) -> StealthWatcher:
	var below: StealthWatcher = null
	var best_distance: float = Units.m(_tuning.number("drop.reach_m"))
	for watcher: StealthWatcher in _enemies(move.to, best_distance, move.level_to):
		var distance: float = move.to.distance_to(watcher.body.global_position)
		if distance <= best_distance:
			below = watcher
			best_distance = distance
	return below


func _on_move_finished(move: TraversalMove) -> void:
	if move.kind != TraversalMove.DROP:
		return
	_fall = null
	# The preview can move away or become aware. Only this fresh query decides the hit.
	var below := _below(move)
	if below == null:
		return
	_is_cushioned = true
	if is_unaware(below):
		_kill(below)
		finished.emit(below.body)
	else:
		_hit(
			below,
			_tuning.number("drop.damage"),
			_tuning.number("drop.stagger"),
			_tuning.number("drop.knockback_m")
		)


## Landing on somebody does not hurt.
func _soften_fall(info: DamageInfo) -> void:
	if _is_cushioned and info.type == DamageInfo.FALL:
		info.amount = 0.0


# --- Both


func _kill(victim: StealthWatcher) -> void:
	var health: HealthComponent = HealthComponent.of(victim.body)
	# Enough to go through any armour.
	_hit(victim, health.max_health * _tuning.number("takedown.overkill"), 0.0, 0.0)
	if health.is_dead():
		Events.progress.experience_gained.emit(WITS, _tuning.number("takedown.experience"))


func _hit(target: StealthWatcher, amount: float, stagger: float, knockback_m: float) -> void:
	var info: DamageInfo = DamageInfo.create(amount, DamageInfo.BLUNT, _player, &"player")
	info.level = LevelBody.level_of(target.body)
	info.position = target.body.global_position
	info.direction = _player.global_position.direction_to(info.position)
	info.stagger = stagger
	info.knockback = knockback_m
	info.meta[&"takedown"] = true
	if _hurtbox_of(target).receive(info):
		CombatImpact.show(self, target.body, info, _tuning.number("takedown.hit_stop_seconds"))


func _hurtbox_of(watcher: StealthWatcher) -> Hurtbox:
	return watcher.body.get_node("Hurtbox") as Hurtbox


# --- Shared poses


func _watch_grab(actor: Node, kind: StringName) -> void:
	if kind == &"enemy.crawler" and actor is Infected and not _grabs.has(actor):
		_grabs.append(actor as Infected)


func _grabbing() -> InfectedCrawlerRig:
	for index: int in range(_grabs.size() - 1, -1, -1):
		var enemy := _grabs[index]
		if not is_instance_valid(enemy) or enemy.state != Infected.State.ATTACK:
			_grabs.remove_at(index)
			continue
		var mind := enemy.behaviour as CRAWLER
		if mind != null and mind.holds() == _player:
			return enemy.rig() as InfectedCrawlerRig
	return null


func _process(delta: float) -> void:
	if _hero == null or _player == null:
		return
	var current := TraversalComponent.of(_player).current
	if _victim != null and is_instance_valid(_victim.body):
		var t := 1. - _left / _span
		_take(_victim, _first, _second, t, .31)
		return
	if current != null and current.kind == TraversalMove.DROP and _fall != null:
		if (
			is_instance_valid(_fall.body)
			and _fall.is_active()
			and is_unaware(_fall)
			and LevelBody.level_of(_fall.body) == current.level_to
			and (
				_fall.body.global_position.distance_to(current.to)
				<= Units.m(_tuning.number("drop.reach_m"))
			)
		):
			var t := clampf(_air_time / current.seconds, 0, 1)
			_take(_fall, &"takedown_drop", &"taken_drop", t, .84)
			return
		_fall = null
	var holder := _grabbing()
	if holder != _biting:
		if (
			holder == null
			and current == null
			and not _hero.is_acting()
			and not HealthComponent.of(_player).is_dead()
		):
			_hero.play(&"break_free")
		_biting = holder
		_bite_time = 0.
	if holder != null and current == null:
		_bite_time += delta
		var t := fposmod(_bite_time / _hero.def.clips[&"gripped"].seconds, 1.)
		_pair.align(
			holder,
			_hero,
			&"grip",
			&"gripped",
			holder.bite_share(),
			t,
			smoothstep(0, .15, _bite_time),
			&"leg_l"
		)
		return
	var use := Interactor.of(_player)
	if (
		use != null
		and is_instance_valid(use.target)
		and use.target.prompt_key == &"companions.help_up"
	):
		var t := use.hold_progress
		if t > 0 and t < 1:
			var friend := _figure(use.target.get_parent())
			if friend != null and friend.has_animation(&"rise"):
				_pair.align(_hero, friend, &"rescue", &"rise", t, t, _weight(t, .31), &"hand_l")
				return
	_pair.clear()


func _take(
	target: StealthWatcher, first: StringName, second: StringName, t: float, meet: float
) -> void:
	var figure := _figure(target.body)
	if figure == null or not figure.has_animation(second):
		_hero.paired_pose(first, t)
		return
	_pair.align(_hero, figure, first, second, t, t, _weight(t, meet), &"torso")


static func _weight(t: float, meet: float) -> float:
	var begin := .49 if meet > .5 else 0.
	var leave := .86 if meet > .5 else .72
	return smoothstep(begin, meet, t) * (1. - smoothstep(leave, 1., t))


static func _figure(actor: Node) -> ArtRig:
	for child: Node in actor.get_children():
		if child is ArtRig:
			return child as ArtRig
	return null


## The offset belongs to the drawing only and is rebuilt from the two rest positions
## on every draw. Scaling, facing and different parent spaces are already in the sockets.
class Contact:
	var first: StringName
	var second: StringName
	var _lead: ArtRig
	var _partner: ArtRig

	func clear() -> void:
		if first == &"":
			return
		if is_instance_valid(_lead) and _lead.is_inside_tree():
			_lead.advance(0.)
		if is_instance_valid(_partner) and _partner.is_inside_tree():
			_partner.advance(0.)
		_lead = null
		_partner = null
		first = &""
		second = &""

	func align(
		a: ArtRig,
		b: ArtRig,
		lead: StringName,
		follow: StringName,
		ta: float,
		tb: float,
		weight: float,
		socket: StringName
	) -> void:
		if a != _lead or b != _partner:
			clear()
			_lead = a
			_partner = b
		first = lead
		second = follow
		var left := a.paired_pose(lead, ta)
		var right := b.paired_pose(follow, tb)
		var goal := b.socket(socket).global_position
		var delta := goal - a.socket(&"hand_l").global_position
		var offset := delta * (.5 * weight)
		left.global_position += offset
		right.global_position -= offset
