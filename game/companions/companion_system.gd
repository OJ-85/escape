class_name CompanionSystem
extends Node
## Everybody who can be rescued: where they are, what they were told, and how they are. Brings
## them into play with the ground they stand on. A world system. See docs/features/companions.md.

const GROUP: StringName = &"companion_system"
const SECTION: StringName = &"companions"

var trail: CompanionTrail = CompanionTrail.new()
var household: CompanionHousehold = CompanionHousehold.new(self)

## By the ID of the person, `npc.*`.
var _people: Dictionary[StringName, CompanionState] = {}
var _until_check: float = 0.0
var _tuning: TuningTable = Content.tuning(&"companions")


static func current(tree: SceneTree) -> CompanionSystem:
	return tree.get_first_node_in_group(GROUP) as CompanionSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	for def: CompanionDef in CompanionDef.all():
		_people[def.npc] = CompanionState.new(def)
	Events.progress.quest_changed.connect(_on_quest_changed)
	Events.player.respawned.connect(_on_respawned)
	household.listen()
	Services.save.register_section(SECTION, save_state, load_state)
	_add_target_rule.call_deferred()


func _physics_process(delta: float) -> void:
	var player: Node2D = player_body()
	if player == null:
		return
	trail.record(player)
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = _tuning.number("check_seconds")
		update()


# --- Who is there


func player_body() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


## Null for people who are no companions.
func state_of(npc_id: StringName) -> CompanionState:
	return _people.get(npc_id)


## The body of a companion who is in play, or null.
func find(npc_id: StringName) -> Npc:
	var state: CompanionState = state_of(npc_id)
	return state.body if state != null and state.is_present() else null


func everybody() -> Array[CompanionState]:
	return _people.values()


## All who joined and live, wherever they are.
func with_us() -> Array[CompanionState]:
	return everybody().filter(func(state: CompanionState) -> bool: return state.is_with_us())


func followers() -> Array[CompanionState]:
	return with_us().filter(
		func(state: CompanionState) -> bool: return state.order == CompanionState.FOLLOW
	)


## With this skill, joined, alive and on their feet.
func has_skill(skill: StringName) -> bool:
	return with_us().any(
		func(state: CompanionState) -> bool: return state.def.skill == skill and not state.is_down()
	)


# --- What they are told


## They leave with the player.
func join(npc_id: StringName) -> void:
	var state: CompanionState = state_of(npc_id)
	if state == null or state.is_dead or state.order != CompanionState.STRANDED:
		return
	_set_order(state, CompanionState.FOLLOW)
	CompanionEvents.bus().joined.emit(npc_id)


## Returns false when they cannot do that: not joined, dead, down, or without a home to go to.
func give_order(npc_id: StringName, order: StringName) -> bool:
	var state: CompanionState = state_of(npc_id)
	if state == null or not state.is_with_us() or state.is_down():
		return false
	if order not in CompanionState.ORDERS:
		return false
	if order == CompanionState.HOME and not household.exists():
		return false
	state.is_mustered = false
	_set_order(state, order)
	return true


func give_role(npc_id: StringName, role: StringName) -> void:
	var state: CompanionState = state_of(npc_id)
	if state != null:
		state.role = role


func heal(npc_id: StringName, amount: float) -> void:
	var state: CompanionState = state_of(npc_id)
	if state == null or not state.is_with_us() or state.is_down():
		return
	if state.is_present():
		HealthComponent.of(state.body).heal(amount)
		state.note_body()
	elif state.health >= 0.0:
		state.health = minf(state.health + amount, state.max_health())


## Brings everybody who is with us to a place, wherever they were. For the last step of a route.
## Returns how many came.
func muster(spot: StorySpot, order: StringName = CompanionState.WAIT) -> int:
	var player: Node2D = player_body()
	var number: int = 0
	for state: CompanionState in with_us():
		remove_body(state)
		state.down_left = 0.0
		state.health = maxf(state.health, 1.0) if state.health >= 0.0 else -1.0
		state.region = region_now()
		state.level = spot.level
		state.position = spot.position
		if player != null and CompanionSpots.is_loaded(get_tree(), spot.position, spot.level):
			var from_m: float = _tuning.number("catch_up.beside_m") + number * 0.5
			state.position = CompanionSpots.beside(player, spot.position, spot.level, from_m)
		_set_order(state, order)
		state.is_mustered = true
		number += 1
		update()
	return number


# --- In and out of play


## The region that is open, or empty outside of regions.
func region_now() -> StringName:
	return RegionService.current().region_id


## Puts everybody where they belong. Happens by itself about twice a second.
func update() -> void:
	var player: Node2D = player_body()
	if player == null:
		return
	household.update()
	for state: CompanionState in everybody():
		if state.is_present():
			_look_after(state)
		elif not state.is_dead:
			_bring(state, player)


## Puts a follower who lost the way down somewhere else.
func put(state: CompanionState, at: Vector2, level: Layers.Level) -> void:
	state.position = at
	state.level = level
	state.region = region_now()
	if not state.is_present():
		return
	state.body.global_position = at
	if LevelBody.level_of(state.body) != level:
		WorldRoot.current(get_tree()).change_level(state.body, level)


## They walk home out of sight, and are there after the time that it takes.
func leave_for_home(state: CompanionState) -> void:
	state.note_body()
	remove_body(state)
	state.arrives = GameClock.total_minutes() + household.travel_minutes(state)


func remove_body(state: CompanionState) -> void:
	if state.is_present():
		state.note_body()
		state.body.queue_free()
	state.body = null


## Called by the body when nobody helped in time.
func note_death(state: CompanionState) -> void:
	state.note_body()
	state.is_dead = true
	state.down_left = 0.0
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	if escape != null:
		escape.set_survivor(state.def.npc, false)
	_toast(&"companions.toast.died", state)
	CompanionEvents.bus().died.emit(state.def.npc)


func note_down(state: CompanionState) -> void:
	state.down_left = _tuning.number("down.seconds")
	_toast(&"companions.toast.down", state)
	CompanionEvents.bus().went_down.emit(state.def.npc)


## The first arrival in a hideout, whether they walked in or were sent ahead.
func note_safe(state: CompanionState) -> void:
	if state.is_safe:
		return
	state.is_safe = true
	state.role = state.def.skill
	_set_order(state, CompanionState.HOME)
	_toast(&"companions.toast.safe", state)
	CompanionEvents.bus().reached_home.emit(state.def.npc)


func _toast(text_key: StringName, state: CompanionState) -> void:
	var person: String = Localization.text(state.def.name_key())
	Events.ui.toast_requested.emit(text_key, {"name": person})


func _set_order(state: CompanionState, order: StringName) -> void:
	state.note_body()
	state.order = order
	state.since = GameClock.total_minutes()
	state.home_spot = Vector2.INF
	if state.region == &"":
		state.region = region_now()
	if state.is_present():
		CompanionBrain.of(state.body).begin_order()
	CompanionEvents.bus().order_changed.emit(state.def.npc, order)


func _look_after(state: CompanionState) -> void:
	var brain: CompanionBrain = CompanionBrain.of(state.body)
	if brain.is_moving():
		return
	var at: Vector2 = state.body.global_position
	if not CompanionSpots.is_loaded(get_tree(), at, LevelBody.level_of(state.body)):
		if state.is_dead or state.order != CompanionState.FOLLOW or state.is_down():
			remove_body(state)
		else:
			brain.catch_up_now()


func _bring(state: CompanionState, player: Node2D) -> void:
	match state.order:
		CompanionState.STRANDED:
			var spot: StorySpot = state.def.find_spot(get_tree())
			if spot == null:
				return
			state.position = spot.position
			state.level = spot.level
			state.region = region_now()
		CompanionState.HOME:
			if not state.is_home():
				return
			note_safe(state)
			if not household.settle(state, player):
				return
		CompanionState.FOLLOW:
			_bring_follower(state, player)
		_:
			_send_home_if_forgotten(state)
	if state.region == region_now():
		if CompanionSpots.is_loaded(get_tree(), state.position, state.level):
			_spawn(state)


## Whoever follows comes along to other regions, and is never far after loading a save.
func _bring_follower(state: CompanionState, player: Node2D) -> void:
	var level: Layers.Level = LevelBody.level_of(player)
	var is_near: bool = (
		state.region == region_now()
		and state.level == level
		and (
			state.position.distance_to(player.global_position)
			< Units.m(_tuning.number("catch_up.far_m"))
		)
	)
	if is_near or (state.is_down() and state.region == region_now()):
		return
	var beside: float = _tuning.number("catch_up.beside_m")
	put(state, CompanionSpots.beside(player, player.global_position, level, beside), level)


## Nobody waits for ever where they were left. They only go when no one is looking.
func _send_home_if_forgotten(state: CompanionState) -> void:
	var hours: float = (GameClock.total_minutes() - state.since) / 60.0
	if state.is_mustered or state.is_down() or not household.exists():
		return
	if hours >= _tuning.number("wait.home_after_hours"):
		_set_order(state, CompanionState.HOME)
		state.arrives = GameClock.total_minutes() + household.travel_minutes(state)


func _spawn(state: CompanionState) -> void:
	var npc: Npc = Npc.create(state.def.npc)
	npc.add_child(CompanionBrain.new(state, self))
	WorldRoot.current(get_tree()).spawn(npc, state.position, state.level)
	if state.health >= 0.0:
		HealthComponent.of(npc).health = state.health
	npc.global_rotation = Rng.fixed(&"companions.facing", state.def.id).randf() * TAU
	state.body = npc


# --- Saving


func save_state() -> Dictionary:
	var people: Dictionary = {}
	for state: CompanionState in everybody():
		# Whoever was never met is as their definition says.
		if state.order != CompanionState.STRANDED or state.is_dead:
			people[String(state.def.npc)] = state.save_state()
	return {"people": people, "household": household.save_state()}


func load_state(data: Dictionary) -> void:
	var people: Dictionary = data["people"]
	for npc_id: StringName in _people:
		remove_body(_people[npc_id])
		_people[npc_id] = CompanionState.new(_people[npc_id].def)
		# Somebody who was cut from the game is forgotten.
		if people.has(String(npc_id)):
			_people[npc_id].load_state(people[String(npc_id)] as Dictionary)
	household.load_state(data["household"] as Dictionary)
	_until_check = 0.0


# --- What happens around them


## The infected leave a companion alone who gives them no reason. So a companion never spoils
## the player's stealth, and hiding works.
func _add_target_rule() -> void:
	var infected: InfectedSystem = InfectedSystem.current(get_tree())
	if infected != null:
		infected.target_rules.append(_may_target)


func _may_target(infected: Infected, target: Node2D) -> bool:
	var brain: CompanionBrain = CompanionBrain.of(target)
	return brain == null or brain.is_prey_of(infected)


## Everybody who is with us gets out when the last step of a route is done. The quest applies
## its own effects after this, so a route can still leave somebody behind.
func _on_quest_changed(quest_id: StringName, quest_state: StringName) -> void:
	if quest_state not in [QuestLog.COMPLETED, QuestLog.FAILED]:
		return
	if not RouteDef.all().any(func(route: RouteDef) -> bool: return route.finale == quest_id):
		return
	var escape: EscapeSystem = EscapeSystem.current(get_tree())
	for state: CompanionState in with_us():
		if quest_state == QuestLog.COMPLETED:
			if escape != null and not state.is_down():
				escape.set_survivor(state.def.npc)
		elif state.is_mustered:
			state.is_mustered = false
			if household.exists():
				_set_order(state, CompanionState.HOME)


## Whoever was with the player brought them home.
func _on_respawned(_player: Node2D) -> void:
	for state: CompanionState in followers():
		state.down_left = 0.0
		if household.exists():
			remove_body(state)
			_set_order(state, CompanionState.HOME)
			state.arrives = 0.0
			_toast(&"companions.toast.carried", state)
