class_name CantorBehaviour
extends InfectedSkirmisher
## Stays behind the others and hums. While it hums, infected near it are faster and hard to hurt,
## and the Viral Load of everybody who hears it rises. Walls and closed doors stop the hum, a
## stagger ends it, and between two hums it needs breath.

const PULSE_SECONDS: float = 0.25
const NOISE_SECONDS: float = 1.0
const HUM: StringName = &"sfx.infected.cantor_hum"

var _voice: int = AudioService.NO_VOICE
var _until_pulse: float = 0.0
var _until_noise: float = 0.0


func setup(infected: Infected) -> void:
	super(infected)
	# Others must not come to look what the noise is. They only grow stronger.
	NoiseEmitter.of(body).team = body.def.team


func is_humming() -> bool:
	return is_special() and _phase == AttackPhase.ACTIVE and body.state == Infected.State.ATTACK


func wants_special(target: Node2D) -> bool:
	return _distance_m(target) <= body.def.param("hum_from_m")


func _special_begins() -> void:
	_timer = body.def.param("hum_seconds")
	_until_pulse = 0.0
	_until_noise = 0.0
	_voice = Services.audio.play_on(HUM, body)


func _special_runs(delta: float) -> bool:
	_until_pulse -= delta
	if _until_pulse <= 0.0:
		_until_pulse += PULSE_SECONDS
		_pulse()
	_until_noise -= delta
	if _until_noise <= 0.0:
		_until_noise += NOISE_SECONDS
		NoiseEmitter.of(body).emit_noise(&"noise.cantor.hum")
	return _timer > 0.0


func _special_ends() -> void:
	if _voice != AudioService.NO_VOICE:
		Services.audio.stop(_voice, 0.4)
		_voice = AudioService.NO_VOICE


## Whether the hum carries to somebody: near enough, and nothing solid in between.
func reaches(entity: Node2D) -> bool:
	var level: Layers.Level = LevelBody.level_of(body)
	if LevelBody.level_of(entity) != level or _distance_m(entity) > body.def.param("hum_reach_m"):
		return false
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		body.global_position, entity.global_position, Layers.bit(Layers.Category.SOLID, level)
	)
	return body.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _pulse() -> void:
	for node: Node in body.get_tree().get_nodes_in_group(Groups.INFECTED):
		var other: Infected = node as Infected
		if other == null or other == body or other.def == null or not reaches(other):
			continue
		CantorFervour.give(other, body.def)
	for target: Node2D in body.system.targets():
		var meter: MeterComponent = MeterComponent.of(target, MeterComponent.VIRAL_LOAD)
		if meter != null and reaches(target):
			meter.value += body.def.param("viral_load_per_second") * PULSE_SECONDS
