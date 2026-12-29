class_name HumanGunplay
extends RefCounted
## Where somebody with a gun goes in a fight. HumanBrain asks it a few times a second.

enum Step { OPEN, TO_COVER, COVERED, PEEK }

var cover: HumanTactics.Cover = null
var step: Step = Step.OPEN
## 1 or -1 while going around the target on that side, otherwise 0. Set by the squad.
var flank_side: float = 0.0
var flank_spot: Vector2 = HumanTactics.NOWHERE

var _body: Human = null
var _tuning: TuningTable = Content.tuning(&"humans")
var _timer: float = 0.0
var _until_search: float = 0.0
var _until_sidestep: float = 0.0
var _flank_target: Vector2 = Vector2.INF
var _arrived: bool = false


func _init(body: Human) -> void:
	_body = body


func reset() -> void:
	cover = null
	step = Step.OPEN
	flank_side = 0.0
	flank_spot = HumanTactics.NOWHERE
	_until_search = 0.0
	_until_sidestep = 0.0


func go_around(side: float) -> void:
	flank_side = side
	_flank_target = Vector2.INF
	_arrived = false
	cover = null
	_body.say(&"flank")


## Whether to shoot at the place where the target was last seen, to keep it there.
func is_suppressing() -> bool:
	if _body.squad == null or flank_side != 0.0 or _body.mover.moving:
		return false
	if step != Step.PEEK and not (step == Step.OPEN and _is_holding()):
		return false
	return _body.squad.unseen_seconds < _tuning.number("squad.suppress_s")


func move(delta: float) -> void:
	var senses: HumanSenses = _body.senses
	var offset: Vector2 = _body.global_position - senses.last_known
	_body.mover.face(senses.last_known)
	if senses.sees_target and offset.length() < Units.m(_body.traits.near_m):
		var back: Vector2 = offset.normalized() * Units.m(_tuning.number("fight.back_off_m"))
		_walk(_body.global_position + back)
	elif flank_side != 0.0 and _flank():
		return
	elif _body.traits.takes_cover and _use_cover(delta):
		return
	elif not senses.sees_target and _is_holding():
		_hold_still()
	elif not senses.sees_target or offset.length() > Units.m(_body.traits.far_m):
		_run(senses.last_known)
	else:
		_sidestep(delta, offset)


## Returns false when there is no way around.
func _flank() -> bool:
	var senses: HumanSenses = _body.senses
	if _flank_target.distance_to(senses.last_known) > Units.m(_tuning.number("flank.renew_m")):
		var holder: Human = _body.squad.holder() if _body.squad != null else null
		var from: Vector2 = holder.global_position if holder != null else _body.global_position
		_flank_target = senses.last_known
		_arrived = false
		flank_spot = HumanTactics.find_flank(_body, _flank_target, from, flank_side)
	if flank_spot == HumanTactics.NOWHERE:
		return false
	_arrived = _arrived or (senses.sees_target and _is_beside())
	if _arrived:
		return senses.sees_target and _hold_still()
	_run(flank_spot)
	if not senses.sees_target:
		_body.mover.face(Vector2.INF)
	_arrived = not _body.mover.moving or _is_at(flank_spot)
	return true


## Others are on their way around, so it keeps the target where it is.
func _is_holding() -> bool:
	return _body.squad != null and flank_side == 0.0 and not _body.squad.flank_spots().is_empty()


## Far enough around that the target cannot hide from both.
func _is_beside() -> bool:
	var holder: Human = _body.squad.holder() if _body.squad != null else null
	if holder == null:
		return false
	return HumanTactics.is_beside(
		_body.senses.last_known, holder.global_position, _body.global_position
	)


func _hold_still() -> bool:
	_body.mover.stop()
	return true


## Hides, reloads, steps out to shoot, and hides again. Returns false without any cover.
func _use_cover(delta: float) -> bool:
	var threat: Vector2 = _body.senses.last_known
	_until_search -= delta
	if cover != null and not HumanTactics.is_good(_body, cover, threat):
		cover = null
	if cover == null:
		step = Step.OPEN
		if _until_search > 0.0:
			return false
		_until_search = _tuning.number("cover.search_seconds")
		var taken: Array[Vector2] = []
		var flanks: Array[Vector2] = []
		if _body.squad != null:
			taken = _body.squad.claimed(_body)
			flanks = _body.squad.flank_spots()
		cover = HumanTactics.find_cover(_body, threat, taken, flanks)
		if cover == null:
			return false
		step = Step.TO_COVER
	_timer -= delta
	match step:
		Step.TO_COVER:
			_run(cover.hide)
			if _is_at(cover.hide) or not _body.mover.moving:
				step = Step.COVERED
				_timer = _random("cover.hide_min_s", "cover.hide_max_s")
				if _body.gun.rounds < _body.gun.def.magazine / 2.0:
					_body.gun.reload()
		Step.COVERED:
			_body.mover.stop()
			if _timer <= 0.0 and not _body.gun.is_reloading():
				step = Step.PEEK
				_timer = _random("cover.peek_min_s", "cover.peek_max_s")
		Step.PEEK:
			_walk(cover.peek)
			if _timer <= 0.0 or _body.gun.is_reloading():
				step = Step.TO_COVER
	return true


## Does not stand still while it is seen.
func _sidestep(delta: float, offset: Vector2) -> void:
	_until_sidestep -= delta
	if _until_sidestep > 0.0:
		if _body.mover.goal.distance_to(_body.senses.last_known) < Units.PER_METRE:
			_body.mover.stop()
		return
	_until_sidestep = _random("fight.sidestep_min_s", "fight.sidestep_max_s")
	var side: float = 1.0 if Rng.stream(&"humans").randf() < 0.5 else -1.0
	var way: Vector2 = offset.normalized().orthogonal() * side
	_walk(_body.global_position + way * Units.m(_tuning.number("fight.sidestep_m")))


func _is_at(place: Vector2) -> bool:
	return _body.global_position.distance_to(place) <= Units.m(_tuning.number("move.arrive_m"))


func _run(to: Vector2) -> void:
	_body.mover.go_to(to, _body.def.chase_speed_mps)


func _walk(to: Vector2) -> void:
	_body.mover.go_to(to, _body.def.investigate_speed_mps)


func _random(from_key: String, to_key: String) -> float:
	return Rng.stream(&"humans").randf_range(_tuning.number(from_key), _tuning.number(to_key))
