class_name CompanionState
extends RefCounted
## What is remembered about one companion, whether they are in play just now or not.
## CompanionSystem owns it.

## Not with us yet: still where they were left behind.
const STRANDED: StringName = &"stranded"
const FOLLOW: StringName = &"follow"
const WAIT: StringName = &"wait"
const HIDE: StringName = &"hide"
const HOME: StringName = &"home"
const ORDERS: Array[StringName] = [FOLLOW, WAIT, HIDE, HOME]

const REST: StringName = &"rest"

var def: CompanionDef = null
var order: StringName = STRANDED
## The work they do at home: a skill, or `rest`.
var role: StringName = REST
## Has been in a hideout of ours at least once.
var is_safe: bool = false
var is_dead: bool = false
## Seconds until somebody who is down dies. Zero for everybody else.
var down_left: float = 0.0
## Below zero means unhurt.
var health: float = -1.0
var region: StringName = &""
var position: Vector2 = Vector2.ZERO
var level: Layers.Level = Layers.Level.STREET
## In-game minutes at which the current order was given.
var since: float = 0.0
## In-game minutes at which they get home. Until then nobody sees them.
var arrives: float = 0.0
## Brought together for the last step of a route, see `CompanionSystem.muster`.
var is_mustered: bool = false
## Their spot at home. Not saved, because it is worked out again.
var home_spot: Vector2 = Vector2.INF
var body: Npc = null


func _init(companion: CompanionDef) -> void:
	def = companion


func is_present() -> bool:
	return is_instance_valid(body) and body.is_inside_tree()


func is_down() -> bool:
	return down_left > 0.0 and not is_dead


## Joined and alive, wherever they are.
func is_with_us() -> bool:
	return order != STRANDED and not is_dead


func is_home() -> bool:
	return is_with_us() and order == HOME and GameClock.total_minutes() >= arrives


func max_health() -> float:
	return (Content.registry(&"npcs").get_def(def.npc) as NpcDef).health


func health_share() -> float:
	return 1.0 if health < 0.0 else health / max_health()


## Copies what the body knows better.
func note_body() -> void:
	if not is_present():
		return
	health = HealthComponent.of(body).health
	var brain: CompanionBrain = CompanionBrain.of(body)
	position = brain.footing()
	level = brain.footing_level()


func save_state() -> Dictionary:
	note_body()
	return {
		"order": String(order),
		"role": String(role),
		"safe": is_safe,
		"dead": is_dead,
		"down": down_left,
		"health": health,
		"region": String(region),
		"position": [position.x, position.y],
		"level": level,
		"since": since,
		"arrives": arrives,
		"mustered": is_mustered,
	}


func load_state(state: Dictionary) -> void:
	order = StringName(state["order"] as String)
	role = StringName(state["role"] as String)
	is_safe = state["safe"] as bool
	is_dead = state["dead"] as bool
	down_left = state["down"] as float
	health = state["health"] as float
	region = StringName(state["region"] as String)
	var at: Array = state["position"]
	position = Vector2(at[0] as float, at[1] as float)
	level = int(state["level"] as float) as Layers.Level
	since = state["since"] as float
	arrives = state["arrives"] as float
	is_mustered = state["mustered"] as bool
	home_spot = Vector2.INF
