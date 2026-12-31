class_name TraversalComponent
extends Node
## Lets the player vault, jump, slide, climb, ride, drop and swing. Attached through the
## `player` slot. Plans come from TraversalProbe; this carries them out and pays for them.

signal started(move: TraversalMove)
signal finished(move: TraversalMove)
## The player asked for a move that cannot be done. `move.refusal` says why.
signal refused(move: TraversalMove)

const KEY: StringName = &"traversal"
const LOCK: StringName = &"traversal"
const GRAPPLE_ITEM: StringName = &"item.grapple_line"
const TOOL_SLOT: StringName = &"tool"
const AGILITY: StringName = &"agility"
## Base poses. A window and an exhausted vault have their own variants.
const POSES: Dictionary[StringName, StringName] = {
	TraversalMove.VAULT: &"vault",
	TraversalMove.JUMP: &"jump",
	TraversalMove.CLIMB: &"climb",
	TraversalMove.MANTLE: &"mantle",
	TraversalMove.GRAPPLE: &"grapple",
	TraversalMove.ZIPLINE: &"zip",
	TraversalMove.SLIDE: &"slide",
	TraversalMove.ROLL: &"dodge",
	TraversalMove.DROP: &"drop",
}

## Unlocked late in the game. Whoever grants it also saves it.
var has_long_jump: bool = false
var flow: TraversalFlow = TraversalFlow.new()
var probe: TraversalProbe = null
## The move under way, or null.
var current: TraversalMove = null

var _player: PlayerController = null
var _motion: TraversalMotion
var _tuning: TuningTable = Content.tuning(&"traversal")
var _time: float = 0.0
var _buffer: float = 0.0
var _swell: float = 0.0
var _is_landing: bool = false
var _until_rescue_check: float = 0.0
var _since_move: float = INF


static func of(node: Node) -> TraversalComponent:
	return Components.find(node, KEY) as TraversalComponent


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _ready() -> void:
	_player = Components.entity_of(self) as PlayerController
	_motion = TraversalMotion.new(_player.get_node("Visual") as ArtRig)
	add_child(_motion)
	var shape: CollisionShape2D = _player.get_node("Shape")
	probe = TraversalProbe.new(_player, (shape.shape as CircleShape2D).radius)
	_player.modifiers.stamina_cost.append(flow.stamina_factor)
	flow.tier_changed.connect(func(tier: int) -> void: Events.player.flow_tier_changed.emit(tier))
	CombatBody.of(_player).staggered.connect(_on_staggered)
	add_child(TraversalGuide.new(self))


func _physics_process(delta: float) -> void:
	if current != null:
		_advance(delta)
		return
	_since_move += delta
	flow.step(delta, Units.to_metres(_player.velocity.length()))
	_check_footing(delta)
	_buffer = maxf(_buffer - delta, 0.0)
	if not _player.has_control():
		_buffer = 0.0
		return
	if Input.is_action_just_pressed(&"use_tool"):
		_use_tool()
	elif Input.is_action_just_pressed(&"traverse"):
		_buffer = _tuning.number("buffer_seconds")
	if _buffer > 0.0 and current == null:
		_try(plan())


func is_moving() -> bool:
	return current != null


## How long ago the last move ended.
func landed_seconds() -> float:
	return _since_move


## What the traverse button would do now.
func plan() -> TraversalMove:
	var at: Vector2 = _player.global_position
	var level: Layers.Level = LevelBody.level_of(_player)
	var wanted: Vector2 = heading()
	if Input.is_action_pressed(&"crouch"):
		return _best_way(
			wanted, func(way: Vector2) -> TraversalMove: return probe.drop(at, way, level)
		)
	var link: TraversalLink = TraversalLink.nearest(
		get_tree(), at, level, Units.m(_tuning.number("link_reach_m"))
	)
	if link != null:
		return plan_link(link)
	var move: TraversalMove = _best_way(
		wanted, func(way: Vector2) -> TraversalMove: return probe.ahead(at, way, level, max_gap_m())
	)
	if move.refusal == TraversalMove.NOTHING and _player.motor.gait == PlayerMotor.Gait.SPRINT:
		return _plan_slide(wanted)
	return move


## The move that a ladder, pipe, ledge or cable offers.
func plan_link(link: TraversalLink) -> TraversalMove:
	var level: Layers.Level = LevelBody.level_of(_player)
	var kind: StringName = TraversalMove.CLIMB
	if link.kind() == &"zipline":
		kind = TraversalMove.ZIPLINE
	elif link.kind() == &"ledge" and link.target_level() > level:
		kind = TraversalMove.MANTLE
	var move: TraversalMove = TraversalMove.create(
		kind, _player.global_position, link.landing(), level
	)
	move.level_to = link.target_level()
	return move


## Where the player wants to go: the stick, or else the way they face.
func heading() -> Vector2:
	var stick: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return stick.normalized() if stick != Vector2.ZERO else Vector2.from_angle(_player.rotation)


func max_gap_m() -> float:
	return _tuning.number("jump.long_max_gap_m" if has_long_jump else "jump.max_gap_m")


## Uses a link that the player picked with the interact button.
func use_link(link: TraversalLink) -> void:
	if current == null and _player.has_control():
		_try(plan_link(link))


## Carries out a plan if it is possible and paid for. Returns whether it began.
func perform(move: TraversalMove) -> bool:
	if current != null or not move.is_possible():
		return false
	var slow_vault := false
	if move.stamina > 0.0 and not _player.stamina.try_spend(move.stamina):
		# Fear gets anyone over a fence, only not quickly.
		if move.kind != TraversalMove.VAULT:
			move.refusal = TraversalMove.TIRED
			return false
		slow_vault = true
		move.seconds *= _tuning.number("tired_factor")
	current = move
	_time = 0.0
	_buffer = 0.0
	_is_landing = false
	_swell = _tuning.number("%s.swell" % _values_of(move.kind))
	_player.set_control_lock(LOCK, true)
	_player.velocity = Vector2.ZERO
	if move.from.distance_to(move.to) > 1.0:
		_player.rotation = move.direction().angle()
	if move.kind != TraversalMove.SLIDE and move.kind != TraversalMove.ROLL:
		_player.collision_mask = 0
	_motion.begin(move, POSES[move.kind], slow_vault)
	started.emit(move)
	return true


func _try(move: TraversalMove) -> void:
	if move.refusal == TraversalMove.NOTHING:
		return
	_buffer = 0.0
	if not perform(move):
		refused.emit(move)
		Services.audio.play_ui(&"sfx.ui.error")


func _use_tool() -> void:
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	var tool: ItemStack = inventory.worn(TOOL_SLOT) if inventory != null else null
	if tool == null or tool.item_id != GRAPPLE_ITEM:
		# Another tool may answer the button.
		if tool == null:
			Events.ui.toast_requested.emit(&"traversal.grapple.none", {})
			refused.emit(
				TraversalMove.refused(
					TraversalMove.GRAPPLE, TraversalMove.NO_LINE, _player.global_position
				)
			)
		return
	var aim: Vector2 = Vector2.from_angle(_player.rotation)
	var move: TraversalMove = probe.grapple(
		_player.global_position, aim, LevelBody.level_of(_player)
	)
	if move.refusal == TraversalMove.NO_HOLD:
		Events.ui.toast_requested.emit(&"traversal.grapple.no_hold", {})
	_try(move)


## The way the player points, or the straight line next to it when only that one works.
func _best_way(wanted: Vector2, planner: Callable) -> TraversalMove:
	var move: TraversalMove = planner.call(wanted)
	if move.is_possible():
		return move
	var straight: Vector2 = Vector2.from_angle(snappedf(wanted.angle(), PI / 2.0))
	if absf(wanted.angle_to(straight)) <= deg_to_rad(_tuning.number("snap_degrees")):
		var other: TraversalMove = planner.call(straight)
		if other.is_possible() or move.refusal == TraversalMove.NOTHING:
			return other
	return move


func _plan_slide(way: Vector2) -> TraversalMove:
	var at: Vector2 = _player.global_position
	if _player.test_move(_player.global_transform, way * Units.m(_tuning.number("slide.room_m"))):
		return TraversalMove.refused(TraversalMove.SLIDE, TraversalMove.BLOCKED, at)
	var end: Vector2 = at + way * Units.m(_tuning.number("slide.distance_m"))
	return TraversalMove.create(TraversalMove.SLIDE, at, end, LevelBody.level_of(_player))


func _advance(delta: float) -> void:
	if _is_landing:
		return
	_time = minf(_time + delta, current.seconds)
	var share: float = _time / current.seconds
	if current.kind == TraversalMove.SLIDE or current.kind == TraversalMove.ROLL:
		var way: Vector2 = (current.to - current.from) * delta / current.seconds
		if _player.move_and_collide(way) != null:
			share = 1.0
	else:
		_player.global_position = current.from.lerp(current.to, share)
	_motion.step(share, _swell)
	if share < 1.0:
		return
	if current.changes_level():
		# The player leaves and enters the tree, which must not happen in the middle of a frame.
		_is_landing = true
		_change_level.call_deferred()
	else:
		_finish()


func _change_level() -> void:
	WorldRoot.current(get_tree()).change_level(_player, current.level_to)
	_finish()


func _finish() -> void:
	var move: TraversalMove = current
	_release()
	_since_move = 0.0
	if move.kind not in [TraversalMove.CLIMB, TraversalMove.MANTLE, TraversalMove.ZIPLINE]:
		# Runs on at the pace of the move, so that a chain never stutters.
		var stick: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		if stick.dot(move.direction()) > 0.0:
			var speed: float = move.from.distance_to(move.to) / move.seconds
			var sprint: float = Units.m(Content.tuning(&"player").number("sprint.speed_mps"))
			_player.velocity = move.direction() * minf(speed, sprint)
	NoiseEmitter.of(_player).emit_noise(StringName("noise.traversal.%s" % move.kind))
	if move.changes_level():
		(Events.domain(&"world_map") as WorldMapEvents).link_used.emit(
			_player, move.level_from, move.level_to
		)
	var experience: float = flow.add(move.kind)
	Events.player.traversal_performed.emit(move.kind)
	Events.progress.experience_gained.emit(AGILITY, experience)
	finished.emit(move)
	if move.kind == TraversalMove.DROP:
		_land_from_drop(move)


## Rolling out of a drop needs a direction and some stamina. Without either, it hurts.
func _land_from_drop(drop: TraversalMove) -> void:
	Events.fx.effect_requested.emit(&"fx.dust", drop.to, drop.level_to, {})
	var stick: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if stick != Vector2.ZERO:
		var end: Vector2 = drop.to + stick.normalized() * Units.m(_tuning.number("drop.roll_m"))
		var roll: TraversalMove = TraversalMove.new()
		roll.kind = TraversalMove.ROLL
		roll.from = drop.to
		roll.to = end
		roll.level_from = drop.level_to
		roll.level_to = drop.level_to
		roll.seconds = _tuning.number("drop.roll_seconds")
		roll.stamina = _tuning.number("drop.roll_stamina")
		if perform(roll):
			return
	var hurt: DamageInfo = DamageInfo.create(_tuning.number("drop.damage"), DamageInfo.FALL)
	hurt.level = drop.level_to
	hurt.position = drop.to
	HealthComponent.of(_player).apply_damage(hurt)


func _release(interrupted: bool = false) -> void:
	current = null
	_is_landing = false
	_motion.end(interrupted)
	var body: LevelBody = LevelBody.of(_player)
	_player.collision_mask = Layers.mask(body.collides_with, body.level)
	_player.set_control_lock(LOCK, false)


## A hard hit shakes a climber off.
func _on_staggered(_seconds: float) -> void:
	if current == null or _is_landing:
		return
	if current.kind in [TraversalMove.CLIMB, TraversalMove.MANTLE]:
		var move: TraversalMove = current
		_release(true)
		_player.global_position = move.from
		move.refusal = TraversalMove.BLOCKED
		flow.reset()
		refused.emit(move)


## A game saved in the middle of a jump is loaded over the gap. Puts the player on firm ground.
func _check_footing(delta: float) -> void:
	_until_rescue_check -= delta
	if _until_rescue_check > 0.0:
		return
	_until_rescue_check = _tuning.number("rescue.check_seconds")
	var at: Vector2 = _player.global_position
	var level: Layers.Level = LevelBody.level_of(_player)
	if probe.blockers(at, level, TraversalProbe.POINT) == 0:
		return
	for ring: int in range(1, ceili(_tuning.number("rescue.search_m") * 2.0) + 1):
		for turn: int in 16:
			var spot: Vector2 = at + Vector2.from_angle(turn * TAU / 16.0) * Units.m(ring * 0.5)
			if probe.can_stand(spot, level):
				_player.velocity = Vector2.ZERO
				_player.global_position = spot
				return


## A roll is the end of a drop and shares its numbers.
func _values_of(kind: StringName) -> StringName:
	return &"slide" if kind == TraversalMove.ROLL else kind
