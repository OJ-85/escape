class_name HumanSystem
extends Node
## Runs every fighting human in the world: spawns them, knows who fights whom, and passes on
## noises. A world system. See docs/features/humans.md.

const GROUP: StringName = &"human_system"
## Every HumanUnit, also the dead ones that still lie there.
const UNITS: StringName = &"human_units"

var voices: HumanVoices = HumanVoices.new()
## Each is called with (unit: HumanUnit) and returns false to make it leave the player alone,
## such as one it takes for a colleague. Nothing holds back a unit that the player harmed.
var player_rules: Array[Callable] = []

var _squads: Array[HumanSquad] = []
var _tuning: TuningTable = Content.tuning(&"humans")
var _others: Array[Node2D] = []
var _units: Array[HumanUnit] = []


static func current(tree: SceneTree) -> HumanSystem:
	return tree.get_first_node_in_group(GROUP) as HumanSystem


## The side an entity fights on. Empty for people who take no part.
static func team_of(entity: Node) -> StringName:
	if entity.is_in_group(Groups.PLAYER):
		return &"player"
	if entity.is_in_group(Groups.INFECTED):
		return &"infected"
	return (entity as HumanUnit).team() if entity is HumanUnit else &""


func _enter_tree() -> void:
	add_to_group(GROUP)
	Events.senses.noise_emitted.connect(_on_noise)


func _exit_tree() -> void:
	Events.senses.noise_emitted.disconnect(_on_noise)


func _ready() -> void:
	var infected: InfectedSystem = InfectedSystem.current(get_tree())
	if infected != null:
		infected.target_rules.append(_may_infected_hunt)


## Adds a human to the world. One placed by a map passes the ID the map gave it. Without an ID
## it counts as created in play, and loading a save creates it again.
func spawn(
	enemy_id: StringName, at: Vector2, level: Layers.Level, save_id: StringName = &""
) -> HumanUnit:
	var def: EnemyDef = Content.enemies.get_def(enemy_id) as EnemyDef
	if def == null:
		return null
	var unit: HumanUnit = (load(def.scene) as PackedScene).instantiate() as HumanUnit
	if unit == null:
		push_error("%s is not a human" % enemy_id)
		return null
	unit.def_id = enemy_id
	unit.system = self
	var saveable: Saveable = unit.get_node("Saveable") as Saveable
	saveable.save_id = save_id
	if save_id == &"":
		saveable.save_id = Saveable.make_id("human")
		saveable.respawn_scene = def.scene
	(get_parent() as WorldRoot).spawn(unit, at, level)
	return unit


## Everyone who is alive and still fights.
func units() -> Array[HumanUnit]:
	return _units


## Members of the same side who still fight, without the one that asks.
func mates_of(unit: HumanUnit, within_m: float) -> Array[HumanUnit]:
	return _units.filter(
		func(other: HumanUnit) -> bool:
			return (
				is_instance_valid(other)
				and other != unit
				and other.is_active()
				and other.team() == unit.team()
				and other.level() == unit.level()
				and (other.global_position.distance_to(unit.global_position) <= Units.m(within_m))
			)
	)


func foes_of(unit: HumanUnit) -> Array[Node2D]:
	return _others.filter(
		func(other: Node2D) -> bool: return is_instance_valid(other) and is_foe(unit, other)
	)


func is_foe(unit: HumanUnit, other: Node2D) -> bool:
	if (
		other == unit
		or unit.has_given_up
		or HealthComponent.of(other) == null
		or HealthComponent.of(other).is_dead()
	):
		return false
	var team: StringName = team_of(other)
	if team == &"player":
		return is_against_player(unit)
	if other is HumanUnit and not (other as HumanUnit).is_active():
		return false
	# Whoever wakes a sleeper has a fight, so nobody does.
	if other is Infected and (other as Infected).state == Infected.State.DORMANT:
		return false
	return String(team) in (_tuning.table("foes").get(String(unit.team()), []) as Array)


## People of a faction shoot on sight when it is hostile. Those without one always do.
func is_against_player(unit: HumanUnit) -> bool:
	if unit.is_provoked:
		return true
	for rule: Callable in player_rules:
		if not rule.call(unit) as bool:
			return false
	var faction: StringName = Factions.of_team(unit.team())
	var factions: Factions = Factions.current(get_tree())
	return faction == &"" or factions == null or factions.is_hostile(faction)


## Somebody calls out a foe: everybody of that side in earshot joins the fight as one squad.
## Machines call too, and keep telling the squad where the foe is.
func raise_alarm(caller: HumanUnit) -> void:
	var target: Node2D = caller.senses.valid_target()
	if target == null:
		return
	var at: Vector2 = caller.senses.last_known
	var squad: HumanSquad = _squad_against(caller.team(), target)
	if squad == null:
		squad = HumanSquad.new(target, at)
		_squads.append(squad)
	squad.report(at)
	if caller is Human:
		squad.add(caller as Human)
	for mate: HumanUnit in mates_of(caller, caller.traits.call_m):
		if caller.is_provoked:
			mate.provoke()
		if not is_foe(mate, target):
			continue
		mate.warn(target, at)
		if mate is Human and (mate as Human).state == Human.State.FIGHT:
			squad.add(mate as Human)


func _squad_against(team: StringName, target: Node2D) -> HumanSquad:
	for squad: HumanSquad in _squads:
		if squad.target == target and not squad.is_over() and squad.members[0].team() == team:
			return squad
	return null


## The player attacked one of them, and the others nearby take their side.
func provoke_side(unit: HumanUnit) -> void:
	unit.provoke()
	for mate: HumanUnit in mates_of(unit, _tuning.number("squad.call_m")):
		mate.provoke()


func _physics_process(delta: float) -> void:
	_refresh()
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var asleep: float = Units.m(_tuning.number("sleep_m"))
	for node: Node in get_tree().get_nodes_in_group(UNITS):
		var unit: HumanUnit = node as HumanUnit
		if unit.is_queued_for_deletion() or unit.def == null:
			continue
		if player != null and unit.is_calm():
			if player.global_position.distance_to(unit.global_position) > asleep:
				continue
		unit.advance(delta)
	for squad: HumanSquad in _squads:
		squad.advance(delta)
	_squads = _squads.filter(func(squad: HumanSquad) -> bool: return not squad.is_over())
	voices.advance(delta)


func _refresh() -> void:
	_units.clear()
	_others.clear()
	for node: Node in get_tree().get_nodes_in_group(UNITS):
		var unit: HumanUnit = node as HumanUnit
		# Placed by hand in a scene, or created by loading a save.
		unit.system = self
		if unit.is_active():
			_units.append(unit)
			_others.append(unit)
	for group: StringName in [Groups.PLAYER, Groups.INFECTED]:
		for node: Node in get_tree().get_nodes_in_group(group):
			if node is Node2D and node.is_in_group(Groups.ENTITY):
				_others.append(node as Node2D)


## The Choir lives among them, and nobody bites a machine.
func _may_infected_hunt(_infected: Infected, target: Node2D) -> bool:
	if not target is HumanUnit:
		return true
	return target is Human and team_of(target) != &"choir"


func _on_noise(noise: NoiseEvent) -> void:
	for unit: HumanUnit in _units:
		if not is_instance_valid(unit) or not unit.is_active() or noise.source == unit:
			continue
		var loudness: float = noise.loudness_at(unit.global_position, unit.level())
		if loudness > unit.def.hearing_threshold and _minds(unit, noise):
			unit.hear(noise, loudness)


## Steps of friends are nothing, but a shot of theirs means trouble.
func _minds(unit: HumanUnit, noise: NoiseEvent) -> bool:
	if is_instance_valid(noise.source) and noise.source.is_in_group(Groups.PLAYER):
		return is_against_player(unit) or noise.radius_m >= _tuning.number("sense.loud_m")
	return noise.radius_m >= _tuning.number("sense.loud_m")
