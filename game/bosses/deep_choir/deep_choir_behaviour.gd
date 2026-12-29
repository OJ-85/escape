class_name DeepChoirBehaviour
extends InfectedTypeBehaviour
## Eleven singers who grew into one. While it sings, almost no blow counts and everybody who hears
## it plainly takes in more of the Pale. Only a mine horn is louder: it breaks the song for some
## seconds, and then the mass is soft. From afar it gathers its breath for a ring of sound that
## stone stops and nothing else does. See docs/features/deep_choir.md.

const SONG: StringName = &"sfx.infected.deep_choir_song"
const VOICE: StringName = &"enemy.deep_choir_voice"
const PULSE_SECONDS: float = 0.25
const SHAKE: float = 0.6
const SHAKE_SECONDS: float = 0.4

## Seconds until it finds its voice again. It sings whenever this is not above zero.
var broken_seconds: float = 0.0

var _voice: int = AudioService.NO_VOICE
var _until_pulse: float = 0.0
var _ring: DeepChoirRing = null


func setup(infected: Infected) -> void:
	super(infected)
	var health: HealthComponent = HealthComponent.of(body)
	health.modifiers.append(_take_hit)
	health.damaged.connect(_on_hurt)
	body.tree_exiting.connect(_hush)


func is_singing() -> bool:
	var is_awake: bool = body.state != Infected.State.DORMANT and body.state != Infected.State.DEAD
	return is_awake and broken_seconds <= 0.0


## A horn sounds near it. Returns whether that broke the song.
func break_song() -> bool:
	if not is_singing():
		return false
	broken_seconds = body.def.param("broken_s")
	_hush()
	cry("broken")
	Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS)
	CombatBody.of(body).stagger(body.def.param("daze_s"))
	return true


func act(delta: float) -> void:
	super(delta)
	broken_seconds = maxf(broken_seconds - delta, 0.0)
	if not is_singing():
		_hush()
		return
	if _voice == AudioService.NO_VOICE:
		_voice = Services.audio.play_on(SONG, body)
	_until_pulse -= delta
	if _until_pulse <= 0.0:
		_until_pulse += PULSE_SECONDS
		_pulse()


## Whoever makes a noise near it is prey, so standing still in the dark is a way to be forgotten.
func hear(noise: NoiseEvent, loudness: float) -> void:
	var source: Node2D = noise.source as Node2D if is_instance_valid(noise.source) else null
	var is_awake: bool = body.state != Infected.State.DORMANT
	if source == null or not source.is_in_group(Groups.PLAYER) or not is_awake:
		super(noise, loudness)
		return
	body.perception.alert_to(source)
	body.perception.last_known = noise.position
	if body.state == Infected.State.IDLE or body.state == Infected.State.INVESTIGATE:
		body.play(body.def.sound_notice)
		body.set_state(Infected.State.CHASE)


## Whether its voice carries to a place: near enough, and no stone in between.
func reaches(point: Vector2, reach_m: float) -> bool:
	if body.global_position.distance_to(point) > Units.m(reach_m):
		return false
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		body.global_position, point, Layers.bit(Layers.Category.SOLID, LevelBody.level_of(body))
	)
	return body.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _pulse() -> void:
	var level: Layers.Level = LevelBody.level_of(body)
	for target: Node2D in body.system.targets():
		var meter: MeterComponent = MeterComponent.of(target, MeterComponent.VIRAL_LOAD)
		if meter == null or LevelBody.level_of(target) != level:
			continue
		if reaches(target.global_position, body.def.param("song_reach_m")):
			meter.value += body.def.param("song_load_per_second") * PULSE_SECONDS


func _hush() -> void:
	if _voice != AudioService.NO_VOICE:
		Services.audio.stop(_voice, 0.2)
		_voice = AudioService.NO_VOICE


# --- The crescendo


func wants_special(target: Node2D) -> bool:
	if not is_singing() or _distance_m(target) < body.def.param("ring_nearest_m"):
		return false
	return reaches(target.global_position, body.def.param("ring_from_m"))


func _special_begins() -> void:
	_ring = DeepChoirRing.new()
	_ring.setup(self)
	body.get_parent().add_child(_ring)
	_ring.global_position = body.global_position
	Events.fx.shake_requested.emit(SHAKE, SHAKE_SECONDS)


func _special_runs(_delta: float) -> bool:
	return is_instance_valid(_ring) and not _ring.is_queued_for_deletion()


## Called by the ring for everybody it passes.
func struck_by_ring(target: Node2D) -> void:
	var info: DamageInfo = DamageInfo.create(
		body.def.param("ring_damage"), DamageInfo.BLUNT, body, body.def.team
	)
	info.direction = body.global_position.direction_to(target.global_position)
	info.knockback = body.def.param("ring_knockback_m")
	info.stagger = body.def.param("ring_stagger")
	info.level = LevelBody.level_of(body)
	info.meta[&"enemy"] = body.def.id
	HealthComponent.of(target).apply_damage(info)
	var meter: MeterComponent = MeterComponent.of(target, MeterComponent.VIRAL_LOAD)
	if meter != null:
		meter.value += body.def.param("ring_load")


# --- What it takes, and the voices it sends


func _take_hit(info: DamageInfo) -> void:
	# Loading a save gives the body a new behaviour, and the old one must not count as well.
	if body.behaviour != self or info.type == DamageInfo.FALL:
		return
	if is_singing():
		info.amount *= body.def.param("song_factor")
		return
	info.amount *= body.def.param("broken_factor")
	if info.type == DamageInfo.SLASH:
		# Its armour is the song as much as the bone, so without it a blade does its work.
		info.amount *= body.def.param("broken_slash_factor")


func _on_hurt(info: DamageInfo) -> void:
	var health: HealthComponent = HealthComponent.of(body)
	if body.behaviour != self or health.is_dead():
		return
	var before: float = (health.health + info.amount) / health.max_health
	var marks: int = body.def.param("voice_calls") as int
	if marks_passed(before, health.health / health.max_health, marks) > 0:
		_send_voices.call_deferred()


## How many of the evenly spread marks a fall in health goes past.
static func marks_passed(before: float, after: float, marks: int) -> int:
	var passed: int = 0
	for mark: int in range(1, marks + 1):
		var at: float = mark / (marks + 1.0)
		if before > at and after <= at:
			passed += 1
	return passed


## Singers tear loose from the growths that nobody has cut.
func _send_voices() -> void:
	if not body.is_inside_tree() or body.state == Infected.State.DEAD:
		return
	cry("voices")
	var level: Layers.Level = LevelBody.level_of(body)
	var out: int = 0
	for node: Node in body.get_tree().get_nodes_in_group(Groups.INFECTED):
		out += int(node is Infected and (node as Infected).def_id == VOICE)
	for node: Node in body.get_tree().get_nodes_in_group(DenGrowth.GROUP):
		var growth: DenGrowth = node as DenGrowth
		if growth.is_cut or growth.is_heart:
			continue
		if out >= body.def.param("voice_limit") as int:
			return
		out += 1
		var voice: Infected = body.system.spawn(VOICE, growth.global_position, level)
		Events.fx.effect_requested.emit(&"fx.dust", growth.global_position, level, {})
		var prey: Node2D = body.perception.valid_target()
		if prey != null:
			voice.perception.alert_to(prey)
			voice.set_state(Infected.State.CHASE)
