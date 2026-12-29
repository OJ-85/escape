class_name HumanDrone
extends HumanMachine
## Flies its round over fences and cars, and hangs above whoever it finds. It has no weapon:
## its lamp and its radio bring those who do. It stays under the open sky, so a building is a
## place to get rid of it.

var mover: HumanMover = null

var _pause: float = 0.0
var _search: float = 0.0


func _ready() -> void:
	mover = HumanMover.new(
		self,
		$Agent as NavigationAgent2D,
		[Layers.NavKind.WALK, Layers.NavKind.VAULT] as Array[Layers.NavKind]
	)
	LevelBody.follow(self, mover.apply_level)
	super()


func apply_def() -> void:
	super()
	mover.apply_def(def)


func is_calm() -> bool:
	return super() and _search <= 0.0


## Comes to look at a noise.
func hear(noise: NoiseEvent, _loudness: float) -> void:
	if is_powered and alert == Alert.CALM and not is_blind_to(noise.position):
		_go_and_search(noise.position)


## A roof hides whoever is below it, unless the drone is indoors itself, such as on guard there.
func is_blind_to(place: Vector2) -> bool:
	return _is_indoors(place) and not _is_indoors(global_position)


func _is_indoors(place: Vector2) -> bool:
	return InteriorShade.is_over(get_tree(), place, level())


func _work(delta: float) -> void:
	_pause -= delta
	_search -= delta
	mover.face(Vector2.INF)
	if alert == Alert.CERTAIN:
		_follow()
	elif alert == Alert.SUSPICIOUS and senses.sees_target:
		mover.stop()
		mover.face(senses.last_known)
	elif not mover.moving:
		_go_on(delta)
	mover.step(delta, 1.0)


## Keeps the target in its beam from a little way off.
func _follow() -> void:
	_search = _tuning.number("machine.search_s")
	mover.face(senses.last_known)
	if is_blind_to(senses.last_known):
		mover.stop()
		mover.face(senses.last_known)
		return
	var near: float = _tuning.number("machine.hover_m")
	mover.go_to(senses.last_known, def.chase_speed_mps, near if senses.sees_target else -1.0)


func _go_on(delta: float) -> void:
	if _search > 0.0:
		# Turns on the spot.
		mover.face(global_position + Vector2.from_angle(global_rotation + delta * 40.0) * 32.0)
		return
	if _pause > 0.0:
		return
	_pause = _tuning.number("machine.pause_s")
	var stop: Vector2 = next_on_route()
	if not stop.is_finite():
		var random: RandomNumberGenerator = Rng.stream(&"humans")
		var way: Vector2 = Vector2.from_angle(random.randf_range(0.0, TAU))
		stop = home + way * Units.m(_tuning.number("machine.roam_m")) * random.randf()
	if is_blind_to(stop):
		return
	mover.go_to(stop, def.wander_speed_mps)


func _go_and_search(at: Vector2) -> void:
	_search = _tuning.number("machine.search_s")
	mover.go_to(at, def.investigate_speed_mps, 1.0)


func _on_died(info: DamageInfo) -> void:
	super(info)
	mover.stop()
	($Agent as NavigationAgent2D).avoidance_enabled = false
