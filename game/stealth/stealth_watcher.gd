class_name StealthWatcher
extends RefCounted
## One creature that may notice the player, infected or human. Gives both the same face, and
## remembers what only stealth cares about: distractions, the search and how wary it is.

enum Mood { CALM, SUSPICIOUS, SEARCHING, HUNTING }

var body: Node2D = null
## Seconds for which something else has its attention.
var distracted_seconds: float = 0.0
## Seconds for which it stays wary after losing the player.
var wary_seconds: float = 0.0
## Places it still goes to look before it gives up.
var searches_left: int = 0
## Where it lost the player, and which way the player went.
var lost_at: Vector2 = Vector2.ZERO
var lost_heading: Vector2 = Vector2.RIGHT

var _infected: Infected = null
var _human: Human = null
var _unit: HumanUnit = null
var _lure: Vector2 = Vector2.ZERO
var _tuning: TuningTable = Content.tuning(&"stealth")


func _init(creature: Node2D) -> void:
	body = creature
	_infected = creature as Infected
	_unit = creature as HumanUnit
	_human = creature as Human
	if _infected != null:
		_infected.perception = StealthInfectedPerception.new(_infected, self)
		_infected.state_changed.connect(_on_infected_state)
	else:
		_unit.senses = StealthHumanSenses.new(_unit, self)
		if _human != null:
			_human.state_changed.connect(_on_human_state)


## One that a save has just brought back gets its system a frame later.
static func can_watch(creature: Node) -> bool:
	if creature is Infected:
		return (creature as Infected).system != null
	return creature is HumanUnit and (creature as HumanUnit).system != null


func def() -> EnemyDef:
	return _infected.def if _infected != null else _unit.def


func awareness() -> float:
	return _infected.perception.awareness if _infected != null else _unit.senses.awareness


func sees_player() -> bool:
	var sees: bool = (
		_infected.perception.sees_target if _infected != null else _unit.senses.sees_target
	)
	return sees and _is_player(_target())


func is_active() -> bool:
	if _infected != null:
		return _infected.def != null and _infected.state != Infected.State.DEAD
	return _unit.is_active()


func is_hunting() -> bool:
	if _infected != null:
		return (
			_infected.state in [Infected.State.CHASE, Infected.State.ATTACK, Infected.State.STAGGER]
		)
	if _human != null:
		return _human.state in [Human.State.FIGHT, Human.State.STAGGER]
	return _unit.senses.is_certain()


func is_asleep() -> bool:
	return _infected != null and _infected.state == Infected.State.DORMANT


## A living body and not a machine.
func is_living() -> bool:
	return _infected != null or _human != null


## Whether it would attack the player if it knew.
func is_enemy() -> bool:
	return _infected != null or _unit.system.is_against_player(_unit)


## Somebody holds it from behind. It forgets what it was after and cannot act.
func be_seized(seconds: float) -> void:
	if _infected != null:
		_infected.perception.forget()
	else:
		_unit.senses.forget()
	forget()
	distracted_seconds = 0.0
	CombatBody.of(body).stagger(seconds)


func alert_to(entity: Node2D) -> void:
	if _infected != null:
		_infected.perception.alert_to(entity)
	else:
		_unit.senses.alert_to(entity)


## What it thinks of the player, for the display.
func mood() -> Mood:
	var target: Node2D = _target()
	if not is_active() or is_asleep() or (target != null and not _is_player(target)):
		return Mood.CALM
	if is_hunting():
		return Mood.HUNTING if target != null else Mood.CALM
	if wary_seconds > 0.0 and _is_investigating():
		return Mood.SEARCHING
	return Mood.SUSPICIOUS if awareness() > _tuning.number("marks.from") else Mood.CALM


## Factor on how fast it notices the player.
func attention() -> float:
	var result: float = 1.0
	if distracted_seconds > 0.0:
		result *= _tuning.number("distraction.attention")
	if wary_seconds > 0.0:
		result *= _tuning.number("search.attention")
	return result


## A noise of the player makes it surer that somebody is there, but never certain.
func hear_player(noise: NoiseEvent) -> void:
	var loudness: float = noise.loudness_at(body.global_position, LevelBody.level_of(body))
	if not _hears(loudness):
		return
	if not is_enemy():
		return
	var limit: float = _tuning.number("noise.limit")
	var surer: float = awareness() + loudness * _tuning.number("noise.awareness")
	if awareness() < limit:
		_be_aware(minf(surer, limit), noise.position)


## Something that is not the player draws it away, for some seconds.
func distract(noise: NoiseEvent, seconds: float) -> void:
	var loudness: float = noise.loudness_at(body.global_position, LevelBody.level_of(body))
	if not _hears(loudness):
		return
	distracted_seconds = maxf(distracted_seconds, seconds)
	_lure = noise.position
	# Humans pay no heed to small noises that nobody made. This one they do.
	if _human != null:
		_human.hear(noise, loudness)


func advance(delta: float) -> void:
	distracted_seconds = maxf(distracted_seconds - delta, 0.0)
	wary_seconds = maxf(wary_seconds - delta, 0.0)
	if not _is_idle():
		return
	if distracted_seconds > 0.0:
		_investigate(_lure)
	elif searches_left > 0:
		searches_left -= 1
		_investigate(StealthSearch.next_place(body, lost_at, lost_heading))


## Machines only watch, and neither sleepers nor hunters mind what is going on around them.
func _hears(loudness: float) -> bool:
	return (
		is_living() and loudness > def().hearing_threshold and not is_hunting() and not is_asleep()
	)


func forget() -> void:
	searches_left = 0
	wary_seconds = 0.0


func _lose_player(at: Vector2) -> void:
	if not _is_player(_target()):
		return
	# These go home, or follow orders, instead of looking around.
	for tag: StringName in def().tags:
		if String(tag) in (_tuning.table("search")["never"] as Array):
			return
	if _infected != null and _infected.behaviour is InfectedAmbusher:
		return
	lost_at = at
	lost_heading = body.global_position.direction_to(at)
	searches_left = _tuning.integer("search.places")
	wary_seconds = _tuning.number("search.wary_seconds")


func _on_infected_state(from: Infected.State, to: Infected.State) -> void:
	if to in [Infected.State.CHASE, Infected.State.DORMANT, Infected.State.DEAD]:
		forget()
	elif from == Infected.State.CHASE and to == Infected.State.INVESTIGATE:
		_lose_player(_infected.perception.last_known)


func _on_human_state(from: Human.State, to: Human.State) -> void:
	if to in [Human.State.FIGHT, Human.State.DEAD]:
		forget()
	elif from == Human.State.FIGHT and to == Human.State.INVESTIGATE:
		_lose_player(_human.senses.last_known)


func _is_idle() -> bool:
	if _infected != null:
		return _infected.state == Infected.State.IDLE
	return _human != null and _human.state == Human.State.IDLE


func _is_investigating() -> bool:
	if _infected != null:
		return _infected.state == Infected.State.INVESTIGATE
	return _human != null and _human.state == Human.State.INVESTIGATE


func _investigate(place: Vector2) -> void:
	if _infected != null:
		_infected.behaviour.investigate(place)
	else:
		_human.brain.investigate(place)


func _target() -> Node2D:
	if _infected != null:
		return _infected.perception.valid_target()
	return _unit.senses.valid_target()


func _be_aware(value: float, of_place: Vector2) -> void:
	if _infected != null:
		_infected.perception.awareness = value
		_infected.perception.last_known = of_place
	else:
		_unit.senses.awareness = value
		_unit.senses.last_known = of_place


func _is_player(entity: Node2D) -> bool:
	return entity != null and entity.is_in_group(Groups.PLAYER)
