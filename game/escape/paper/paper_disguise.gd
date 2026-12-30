class_name PaperDisguise
extends Node
## The uniform of a contractor. While the player wears it and behaves, the Containment
## Authority takes them for one of its own. Whoever sees odd conduct grows suspicious, and
## with full suspicion the disguise is blown until they stop looking. A world system.
## See docs/features/paper.md.

signal blown

## Amsel had the lieutenant moved, and the tent was told to look at hands.
const TRANSFERRED: StringName = &"paper.drost_moved"
const GROUP: StringName = &"paper_disguise"
const SECTION: StringName = &"paper_disguise"
## Items with this tag, worn on the body, are a disguise.
const TAG: StringName = &"disguise"
const TEAM: StringName = &"fca"
const FACTION: StringName = &"faction.fca"
const UNIFORM: StringName = &"item.contractor_uniform"
## The clothes of the player's rig in the uniform, and the colour that makes them blue overalls.
const LOOK: StringName = &"survivor"
const TINT: Color = Color("#a9bccb")
## Places with this tag are closed to everybody without business there.
const RESTRICTED: StringName = &"military"

## From 0 to 1.
var suspicion: float = 0.0
## The fault that somebody sees right now, or empty.
var fault: StringName = &""
## Each is called with the player's position and returns true where they have leave to be.
var permits: Array[Callable] = []
## Each is called with (conduct: PaperConduct, player: Node2D) and may add faults and
## attention that only it can know of.
var judges: Array[Callable] = []

var _blown_left: float = 0.0
## Turned against the player because of the disguise, although their side is at peace.
var _provoked: Array[HumanUnit] = []
var _was_worn: bool = false
var _seen_left: float = 0.0
var _until_check: float = 0.0
var _tuning: TuningTable = Content.tuning(&"paper")


static func current(tree: SceneTree) -> PaperDisguise:
	return tree.get_first_node_in_group(GROUP) as PaperDisguise


func _enter_tree() -> void:
	add_to_group(GROUP)
	Events.combat.attack_started.connect(_on_attack_started)


func _exit_tree() -> void:
	Events.combat.attack_started.disconnect(_on_attack_started)


func _ready() -> void:
	Services.save.register_section(SECTION, save_state, load_state)
	HumanSystem.current(get_tree()).player_rules.append(_may_attack)


func _physics_process(delta: float) -> void:
	_until_check -= delta
	if _until_check > 0.0:
		return
	var passed: float = _tuning.number("watch.check_seconds")
	_until_check += passed
	advance(passed)


## Whether somebody stares too hard for sleight of hand.
func is_suspected() -> bool:
	var quests: QuestLog = QuestLog.current(get_tree())
	var is_warned: bool = quests != null and quests.has_flag(TRANSFERRED)
	return suspicion >= _tuning.number("blood.warned_from" if is_warned else "blood.watched_from")


## Whether the player wears the uniform, blown or not.
func is_worn() -> bool:
	var inventory: InventoryComponent = StoryRule.inventory()
	if inventory == null:
		return false
	var def: ItemDef = ItemDef.of(inventory.worn(&"body"))
	return def != null and def.has_tag(TAG)


func is_blown() -> bool:
	return _blown_left > 0.0


## Whether the Authority is fooled. Not in the moment of putting it on, because whoever is
## hunting has to be asked first.
func holds() -> bool:
	return _was_worn and is_worn() and not is_blown()


## Whether somebody is looking at the player, or was a moment ago.
func is_watched() -> bool:
	return _seen_left > 0.0


## Puts the uniform on, a new one if none is carried.
static func dress(inventory: InventoryComponent) -> void:
	var worn: ItemDef = ItemDef.of(inventory.worn(&"body"))
	if worn != null and worn.has_tag(TAG):
		return
	if inventory.count_of(UNIFORM) == 0:
		StoryRules.apply_all([{"do": "give_item", "item": String(UNIFORM)}])
	for index: int in inventory.backpack.size():
		var stack: ItemStack = inventory.backpack.at(index)
		if stack != null and stack.item_id == UNIFORM:
			inventory.equip(inventory.backpack, index)
			return


## Takes the uniform away, worn or carried.
static func undress(inventory: InventoryComponent) -> void:
	inventory.equipment.remove(UNIFORM, 1)
	inventory.spend(UNIFORM, inventory.count_of(UNIFORM))


## Moves suspicion by a share. For conversations, where a wrong answer counts.
func add(amount: float) -> void:
	if not holds():
		return
	suspicion = clampf(suspicion + amount, 0.0, 1.0)
	if suspicion >= 1.0:
		blow()


## Everybody who sees the player knows, and calls the others.
func blow() -> void:
	if is_blown():
		return
	_blown_left = _tuning.number("blown.seconds")
	suspicion = 1.0
	Events.ui.toast_requested.emit(&"paper.toast.blown", {})
	Services.audio.play_ui(&"sfx.humans.trooper_notice")
	_turn_witnesses()
	blown.emit()


## Forgets everything, as a new shift does.
func reset() -> void:
	suspicion = 0.0
	fault = &""
	_blown_left = 0.0
	_calm_down()


func advance(seconds: float) -> void:
	var worn: bool = is_worn()
	if worn and not _was_worn and _is_hunted():
		# Changing clothes in front of them fools nobody.
		blow()
	if worn != _was_worn:
		_show(worn)
	_was_worn = worn
	if is_blown():
		_advance_blown(seconds)
		return
	_seen_left = maxf(_seen_left - seconds, 0.0)
	fault = &""
	if not worn:
		suspicion = maxf(suspicion - _tuning.number("watch.decay_per_s") * seconds, 0.0)
		return
	var player: Node2D = StoryRule.player()
	var seen: PaperConduct = conduct(player, _watchers(player))
	var rate: float = 0.0
	if seen.attention > 0.0:
		_seen_left = _tuning.number("watch.seen_linger_s")
		fault = seen.worst()
		rate = seen.rate() * maxf(seen.attention, _tuning.number("watch.least_attention"))
	if rate > 0.0:
		add(rate * seconds)
	else:
		suspicion = maxf(suspicion - _tuning.number("watch.decay_per_s") * seconds, 0.0)


## What the player is doing, as these see it.
func conduct(player: Node2D, watchers: Dictionary[HumanUnit, float]) -> PaperConduct:
	var result: PaperConduct = PaperConduct.new()
	var held: ItemDef = ItemDef.of(StoryRule.inventory().held())
	result.is_armed = held != null and held.category in [&"weapon", &"throwable"]
	var controller: PlayerController = player as PlayerController
	if controller != null and controller.motor != null:
		result.is_sprinting = controller.motor.gait == PlayerMotor.Gait.SPRINT
	var crouch: StealthCrouch = StealthCrouch.of(player)
	result.is_sneaking = crouch != null and crouch.is_sneaking
	result.is_trespassing = is_trespassing(player.global_position)
	var meter: MeterComponent = MeterComponent.of(player, &"viral_load")
	result.viral_load = meter.value if meter != null else 0.0
	for unit: HumanUnit in watchers:
		result.attention = maxf(result.attention, watchers[unit])
		if unit is Human:
			var gap: float = unit.global_position.distance_to(player.global_position)
			result.nearest_m = minf(result.nearest_m, Units.to_metres(gap))
	for judge: Callable in judges:
		judge.call(result, player)
	return result


func is_trespassing(at: Vector2) -> bool:
	for permit: Callable in permits:
		if permit.call(at) as bool:
			return false
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if RESTRICTED in location.tags and location.bounds().has_point(at):
			return true
	return false


# --- Those who look


## Who of the Authority sees the player, and how well, from 0 to 1.
func _watchers(player: Node2D) -> Dictionary[HumanUnit, float]:
	var result: Dictionary[HumanUnit, float] = {}
	for unit: HumanUnit in _units():
		var machine: HumanMachine = unit as HumanMachine
		if machine != null:
			if not machine.is_powered:
				continue
			if machine.traits.needs_lamp and not machine.lights_up(player.global_position):
				continue
		var rate: float = unit.senses.notice_rate(player)
		if rate > 0.0:
			result[unit] = rate
	return result


func _units() -> Array[HumanUnit]:
	return HumanSystem.current(get_tree()).units().filter(
		func(unit: HumanUnit) -> bool: return is_instance_valid(unit) and unit.team() == TEAM
	)


func _may_attack(unit: HumanUnit) -> bool:
	return unit.team() != TEAM or not holds()


## Whether one of them is after the player already.
func _is_hunted() -> bool:
	var stealth: StealthSystem = StealthSystem.current(get_tree())
	for unit: HumanUnit in _units():
		var watcher: StealthWatcher = stealth.watcher_of(unit) if stealth != null else null
		if watcher != null and watcher.is_hunting() and unit.senses.target == StoryRule.player():
			return true
	return false


func _show(worn: bool) -> void:
	var player: Node2D = StoryRule.player()
	if player == null:
		return
	for child: Node in player.get_children():
		var rig: ArtRig = child as ArtRig
		if rig == null:
			continue
		rig.modulate = TINT if worn else Color.WHITE
		if worn:
			rig.wear(LOOK)
		else:
			rig.take_off()


func _turn_witnesses() -> void:
	var player: Node2D = StoryRule.player()
	if player == null:
		return
	var humans: HumanSystem = HumanSystem.current(get_tree())
	var reach: float = Units.m(_tuning.number("blown.call_m"))
	var is_at_peace: bool = not Factions.current(get_tree()).is_hostile(FACTION)
	for unit: HumanUnit in _units():
		if unit.global_position.distance_to(player.global_position) > reach:
			continue
		if is_at_peace and not unit.is_provoked:
			unit.provoke()
			_provoked.append(unit)
		if unit.level() == LevelBody.level_of(player) and humans.is_against_player(unit):
			unit.warn(player, player.global_position)


func _advance_blown(seconds: float) -> void:
	if _is_hunted():
		_blown_left = _tuning.number("blown.seconds")
		return
	_blown_left -= seconds
	if _blown_left <= 0.0:
		reset()
		if is_worn():
			Events.ui.toast_requested.emit(&"paper.toast.holds_again", {})


func _calm_down() -> void:
	for unit: HumanUnit in _provoked:
		if is_instance_valid(unit):
			unit.is_provoked = false
	_provoked.clear()


func _on_attack_started(attacker: Node, kind: StringName) -> void:
	if not attacker.is_in_group(Groups.PLAYER) or not holds():
		return
	var player: Node2D = attacker as Node2D
	var is_heard: bool = kind == &"shoot" and not _units_within("watch.gunshot_m").is_empty()
	if is_heard or not _watchers(player).is_empty():
		blow()


func _units_within(key: String) -> Array[HumanUnit]:
	var reach: float = Units.m(_tuning.number(key))
	var at: Vector2 = StoryRule.player().global_position
	return _units().filter(
		func(unit: HumanUnit) -> bool: return unit.global_position.distance_to(at) <= reach
	)


# --- Saving


func save_state() -> Dictionary:
	return {"suspicion": snappedf(suspicion, 0.0001), "blown": snappedf(_blown_left, 0.0001)}


func load_state(state: Dictionary) -> void:
	reset()
	suspicion = state.get("suspicion", 0.0) as float
	_blown_left = state.get("blown", 0.0) as float
	_was_worn = is_worn()
	_show(_was_worn)
