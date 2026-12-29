class_name ViralLoad
extends Node
## What the infection has made of the player. The amount itself is the core meter
## `viral_load`; this component knows its state, what that state does, and saves the rest.
##
## The state follows the meter once per physics frame and not at once, because a loaded save
## restores the meter and this component one after the other.

signal state_changed(from: StringName, to: StringName)

const KEY: StringName = &"viral_state"

const CLEAN: StringName = &"clean"
const ATTUNED: StringName = &"attuned"
const KIN: StringName = &"kin"
const TURNING: StringName = &"turning"
const LOST: StringName = &"lost"
## From the lowest load to the highest.
const STATES: Array[StringName] = [CLEAN, ATTUNED, KIN, TURNING, LOST]

## These effects multiply and are 1 when nobody sets them. All others add up from 0.
const FACTORS: Array[StringName] = [
	&"max_health", &"melee_damage", &"price", &"provoke", &"speed", &"stamina_regen", &"viral_gain"
]
const EFFECTS: Array[StringName] = [
	&"sense_m",
	&"night_vision",
	&"unnoticed",
	&"glare",
	&"daylight_damage_per_second",
	&"trade_refused",
	&"false_ripples_per_minute",
	&"phantoms_per_minute",
	&"bleed_stop_seconds",
	&"max_health",
	&"melee_damage",
	&"price",
	&"speed",
	&"stamina_regen",
	&"provoke",
	&"kill_health",
	&"viral_gain",
	&"light_air",
]
## The meter ignores tiny changes, so it can stop just short of a threshold.
const NEARLY: float = 0.001

var state: StringName = CLEAN
## The mutation picked for each state. It stays when the load falls, but sleeps.
var mutations: Dictionary[StringName, StringName] = {}

## Return more effects, by the names above. For perks and gear that work like the infection.
var extra_sources: Array[Callable] = []

var _announced_value: float = -1.0

@onready var body: ViralBody = $Body
@onready var bites: ViralBites = $Bites
@onready var breath: ViralBreath = $Breath
@onready var _meter: MeterComponent = MeterComponent.of(self, MeterComponent.VIRAL_LOAD)


static func of(node: Node) -> ViralLoad:
	return Components.find(node, KEY) as ViralLoad


static func tuning() -> TuningTable:
	return Content.tuning(&"viral")


static func state_at(value: float) -> StringName:
	var result: StringName = CLEAN
	for each: StringName in STATES:
		if value + NEARLY >= tuning().number("states.%s.from" % each):
			result = each
	return result


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _physics_process(_delta: float) -> void:
	refresh()


## Brings the state in line with the meter. Runs by itself; tests call it directly.
func refresh() -> void:
	if not is_equal_approx(_meter.value, _announced_value):
		_announced_value = _meter.value
		Events.progress.viral_load_changed.emit(_meter.value)
	var now: StringName = state_at(_meter.value)
	if now != state:
		var before: StringName = state
		state = now
		state_changed.emit(before, now)
		Events.progress.viral_state_changed.emit(before, now)
	body.apply()


func amount() -> float:
	return _meter.value


## Raises the load, or lowers it with a negative amount.
func add(points: float) -> void:
	_meter.value += points * effect(&"viral_gain") if points > 0.0 else points


func is_at_least(wanted: StringName) -> bool:
	return STATES.find(state) >= STATES.find(wanted)


## The strength of one effect now, such as &"sense_m". See docs/features/viral.md for all.
func effect(id: StringName) -> float:
	var multiplies: bool = id in FACTORS
	var total: float = 1.0 if multiplies else 0.0
	for source: Dictionary in _effect_sources():
		var strength: float = source.get(String(id), 1.0 if multiplies else 0.0) as float
		total = total * strength if multiplies else total + strength
	return total


## For traders: factor on what the player pays, on top of reputation.
func price_factor() -> float:
	return effect(&"price")


## For traders: most of them want nothing to do with someone this far gone.
func is_trade_refused() -> bool:
	return effect(&"trade_refused") > 0.0


## The first state reached whose mutation has not been picked yet, or empty.
func pending_choice() -> StringName:
	for each: StringName in STATES:
		if is_at_least(each) and not mutations.has(each):
			if not ViralMutationDef.offered_by(each).is_empty():
				return each
	return &""


func choose(mutation: ViralMutationDef) -> void:
	mutations[mutation.state] = mutation.id


func save_state() -> Dictionary:
	var picked: Array[String] = []
	for id: StringName in mutations.values():
		picked.append(String(id))
	return {
		"state": String(state),
		"health_factor": body.health_factor,
		"mutations": picked,
	}


func load_state(data: Dictionary) -> void:
	state = StringName(data["state"] as String)
	body.health_factor = data["health_factor"] as float
	mutations.clear()
	for id: String in data.get("mutations", []):
		if Content.registry(ViralMutationDef.KIND).has(StringName(id)):
			choose(ViralMutationDef.find(StringName(id)))


func _effect_sources() -> Array[Dictionary]:
	var sources: Array[Dictionary] = [tuning().table("states.%s.effects" % state)]
	for each: StringName in mutations:
		if is_at_least(each):
			sources.append(ViralMutationDef.find(mutations[each]).effects)
	for extra: Callable in extra_sources:
		sources.append(extra.call() as Dictionary)
	return sources
