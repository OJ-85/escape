class_name HumanSquad
extends RefCounted
## People who fight the same target together. Formed by a call, it shares what one of them sees
## and splits the work: some hold the target from the front while others go around it.

var members: Array[Human] = []
var target: Node2D = null
var last_known: Vector2 = Vector2.ZERO
## Seconds since any of them saw the target.
var unseen_seconds: float = 0.0

var _tuning: TuningTable = Content.tuning(&"humans")
var _contact_seconds: float = 0.0
var _until_orders: float = 0.0


func _init(foe: Node2D, at: Vector2) -> void:
	target = foe
	last_known = at


## Somebody says where the target is, such as a drone above it.
func report(at: Vector2) -> void:
	last_known = at
	unseen_seconds = 0.0
	for member: Human in members:
		if is_instance_valid(member) and not member.senses.sees_target:
			member.senses.alert_to(target, at)


func add(human: Human) -> void:
	if human.squad == self:
		return
	if human.squad != null:
		human.squad.members.erase(human)
	human.squad = self
	members.append(human)


func advance(delta: float) -> void:
	_contact_seconds += delta
	unseen_seconds += delta
	_drop_the_fallen()
	if not is_instance_valid(target):
		return
	for member: Human in members:
		if member.senses.sees_target and member.senses.valid_target() == target:
			last_known = member.senses.last_known
			unseen_seconds = 0.0
	if unseen_seconds <= 0.0:
		report(last_known)
	_until_orders -= delta
	if _until_orders <= 0.0:
		_until_orders = _tuning.number("squad.orders_seconds")
		_give_orders()


func is_over() -> bool:
	return members.is_empty()


## Where the others hide, so that nobody runs to the same corner.
func claimed(by_others_than: Human) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for member: Human in members:
		if member != by_others_than and member.brain.gunplay.cover != null:
			result.append(member.brain.gunplay.cover.hide)
	return result


## Where those who go around are heading.
func flank_spots() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for member: Human in members:
		var plan: HumanGunplay = member.brain.gunplay
		if plan.flank_side != 0.0 and plan.flank_spot != HumanTactics.NOWHERE:
			result.append(plan.flank_spot)
	return result


## Somebody who holds the front, or null.
func holder() -> Human:
	for member: Human in members:
		if member.gun != null and member.brain.gunplay.flank_side == 0.0:
			return member
	return null


func _drop_the_fallen() -> void:
	for index: int in range(members.size() - 1, -1, -1):
		var member: Human = members[index] if is_instance_valid(members[index]) else null
		var stays: bool = (
			member != null
			and member.is_active()
			and member.state in [Human.State.FIGHT, Human.State.STAGGER]
		)
		if stays:
			continue
		members.remove_at(index)
		if member != null:
			member.squad = null
			if member.health.is_dead():
				_mourn()
			member.brain.gunplay.flank_side = 0.0


## The last one left may lose heart.
func _mourn() -> void:
	if members.size() == 1 and is_instance_valid(members[0]):
		members[0].brain.morale.is_alone = true
		members[0].brain.morale.check(target if is_instance_valid(target) else null)


## The nearest gunner always holds. The others go around, on alternating sides, as soon as the
## target has had a moment to settle.
func _give_orders() -> void:
	if _contact_seconds < _tuning.number("squad.flank_after_s"):
		return
	var gunners: Array[Human] = members.filter(
		func(member: Human) -> bool: return member.gun != null
	)
	var flankers: int = 0
	for gunner: Human in gunners:
		flankers += int(gunner.brain.gunplay.flank_side != 0.0)
	var wanted: int = mini(floori(gunners.size() / 2.0), _tuning.integer("squad.flankers_max"))
	if gunners.size() < 2:
		# Alone there is nobody to go around for.
		for gunner: Human in gunners:
			gunner.brain.gunplay.flank_side = 0.0
		return
	gunners.sort_custom(
		func(a: Human, b: Human) -> bool:
			return (
				a.global_position.distance_squared_to(last_known)
				> b.global_position.distance_squared_to(last_known)
			)
	)
	for gunner: Human in gunners:
		if flankers >= wanted:
			return
		if gunner.brain.gunplay.flank_side == 0.0:
			gunner.brain.gunplay.go_around(1.0 if flankers % 2 == 0 else -1.0)
			flankers += 1
