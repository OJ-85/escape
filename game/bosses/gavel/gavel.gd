class_name Gavel
extends HumanDrone
## The hunter drone of the impact range. In the air its armour shrugs off nearly everything.
## It fires bursts, then marks the ground where its prey stands and falls on it. On the ground
## it is open for a moment, and for much longer when it came down on a mine.

signal fell(on_mine: bool)

enum Act { FLY, MARK, DIVE, DOWN, RISE }

const GROUP: StringName = &"gavel"

var act: Act = Act.FLY
## Where it will fall, in the world.
var spot: Vector2 = Vector2.ZERO

var _numbers: TuningTable = Content.tuning(&"gavel")
var _gun: HumanGun = null
var _left: float = 0.0
var _until_dive: float = 0.0
var _until_beep: float = 0.0
var _from: Vector2 = Vector2.ZERO
var _mark: GavelMark = null


func _ready() -> void:
	super()
	add_to_group(GROUP)
	health.modifiers.append(_armour)
	_mark = GavelMark.new()
	add_child(_mark)


func apply_def() -> void:
	super()
	_gun = HumanGun.new($WeaponShooter as WeaponShooter, traits)
	_until_dive = _numbers.number("dive.first_s")


## Whether blows count.
func is_open() -> bool:
	return act == Act.DOWN and not health.is_dead()


func is_calm() -> bool:
	return super() and act == Act.FLY


func _work(delta: float) -> void:
	match act:
		Act.FLY:
			_fly(delta)
		Act.MARK:
			_follow_mark(delta)
		Act.DIVE:
			_dive(delta)
		Act.DOWN:
			_left -= delta
			if _left <= 0.0:
				_begin(Act.RISE, _numbers.number("rise_s"))
				play(&"sfx.gavel.rise")
		Act.RISE:
			_left -= delta
			if _left <= 0.0:
				_begin(Act.FLY, 0.0)
				_until_dive = _rest_seconds()
	_gavel_look().height = _height()


func _fly(delta: float) -> void:
	if alert == Alert.CERTAIN and _is_out_of_range():
		senses.forget()
	if alert != Alert.CERTAIN:
		_recover(delta)
		super._work(delta)
		return
	mover.face(senses.last_known)
	mover.go_to(
		senses.last_known, def.chase_speed_mps, _numbers.number("hover_m") if _sees_prey() else -1.0
	)
	mover.step(delta, 1.0)
	var on_target: bool = _sees_prey() and mover.is_facing(senses.last_known, 12.0)
	_gun.advance(delta, on_target, senses.last_known)
	_until_dive -= delta
	if _until_dive <= 0.0:
		_start_mark()


func _sees_prey() -> bool:
	return senses.sees_target and senses.valid_target() != null


## It guards its field, and whoever leaves the field is let go.
func _is_out_of_range() -> bool:
	return home.distance_to(senses.last_known) > Units.m(_numbers.number("leash_m"))


## Whoever runs away and comes back finds it repaired.
func _recover(delta: float) -> void:
	if senses.awareness <= 0.0 and health.health < health.max_health:
		health.heal(_numbers.number("repair_per_s") * delta)


func _start_mark() -> void:
	mover.stop()
	velocity = Vector2.ZERO
	spot = senses.last_known
	_from = global_position
	_until_beep = 0.0
	_begin(Act.MARK, _numbers.number("dive.mark_s"))
	_mark.show_at(spot, _numbers.number("dive.radius_m"))


## Hangs over the place it marked. The place does not move any more, so there is a way out.
func _follow_mark(delta: float) -> void:
	_left -= delta
	var share: float = 1.0 - _left / _numbers.number("dive.mark_s")
	global_position = _from.lerp(spot, smoothstep(0.0, 0.85, share))
	_mark.share = clampf(share, 0.0, 1.0)
	_until_beep -= delta
	if _until_beep <= 0.0:
		_until_beep = lerpf(0.3, 0.09, clampf(share, 0.0, 1.0))
		Services.audio.play_at(&"sfx.gavel.mark", spot, level())
	if _left <= 0.0:
		global_position = spot
		_begin(Act.DIVE, _numbers.number("dive.fall_s"))
		play(&"sfx.gavel.dive")


func _dive(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_slam()


func _slam() -> void:
	_mark.vanish()
	var radius_m: float = _numbers.number("dive.radius_m")
	var blow: Dictionary = _numbers.table("dive.blow")
	# It survives its own fall, and the mine under it is counted below.
	hurtbox.enabled = false
	WeaponBlast.hurt(self, spot, level(), radius_m, blow, blow["edge"] as float, self)
	var mines: int = _set_off_mines()
	hurtbox.enabled = true
	Events.fx.shake_requested.emit(0.6, 0.3)
	play(&"sfx.gavel.slam")
	NoiseEmitter.of(self).emit_noise(&"noise.gavel.slam")
	_begin(Act.DOWN, _numbers.number("down.mine_s" if mines > 0 else "down.plain_s"))
	fell.emit(mines > 0)
	if mines > 0:
		var info: DamageInfo = DamageInfo.create(
			_numbers.number("down.mine_damage"), DamageInfo.FIRE
		)
		info.position = global_position
		health.apply_damage(info)


func _set_off_mines() -> int:
	var count: int = 0
	var reach: float = Units.m(_numbers.number("dive.mine_reach_m"))
	for node: Node in get_tree().get_nodes_in_group(MilitaryMine.GROUP):
		var mine: MilitaryMine = node as MilitaryMine
		if mine.state == MilitaryMine.State.GONE or mine.level() != level():
			continue
		if mine.global_position.distance_to(spot) <= reach:
			mine.explode()
			count += 1
	return count


## Nearly done for, it falls again and again.
func _rest_seconds() -> float:
	var is_frantic: bool = health.health / health.max_health < _numbers.number("frantic.below")
	return _numbers.number("frantic.rest_s" if is_frantic else "dive.rest_s")


func _begin(next: Act, seconds: float) -> void:
	act = next
	_left = seconds


## From 0 on the ground to 1 in the air.
func _height() -> float:
	match act:
		Act.DIVE:
			return clampf(_left / _numbers.number("dive.fall_s"), 0.0, 1.0)
		Act.DOWN:
			return 0.0
		Act.RISE:
			return 1.0 - clampf(_left / _numbers.number("rise_s"), 0.0, 1.0)
	return 1.0


func _gavel_look() -> GavelLook:
	return look as GavelLook


func _armour(info: DamageInfo) -> void:
	info.amount *= _numbers.number("armour.down" if is_open() else "armour.air")


func _on_died(info: DamageInfo) -> void:
	_mark.vanish()
	super(info)
	_gavel_look().height = 0.0
	# A flag and no kill count, so that a job taken afterwards can still be finished.
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests != null:
		quests.set_flag(&"buffer.gavel_dead")
