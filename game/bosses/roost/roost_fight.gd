class_name RoostFight
extends Node2D
## A `roost deck=<width>x<height>` marker: the lair on the middle of its location's roof.
## Remembers whether the alpha is dead, and puts it back to sleep, healed, when the player
## leaves the deck.

const GROUP: StringName = &"roost_fight"
const ALPHA: StringName = &"enemy.roost_alpha"
## For stories and conversations: the Roost is broken.
const FLAG: StringName = &"brennock.roost_cleared"
## Steps outside the deck that still count as being there.
const MARGIN_M: float = 5.0

var is_won: bool = false
## In world units.
var deck: Rect2 = Rect2()

var _alone_seconds: float = 0.0
var _seen: Infected = null
var _saveable: Saveable = Saveable.new()
var _tuning: TuningTable = Content.tuning(&"brennock")


static func current(tree: SceneTree) -> RoostFight:
	return tree.get_first_node_in_group(GROUP) as RoostFight


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	add_child(_saveable)


func map_setup(marker: MapMarker) -> void:
	_saveable.save_id = marker.save_id
	var sides: PackedStringArray = marker.text("deck", "34x34").split("x")
	var size: Vector2 = Vector2(sides[0].to_float(), sides[1].to_float()) * Units.PER_METRE
	deck = Rect2(marker.location.bounds().get_center() - size / 2.0, size)


func _ready() -> void:
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	if is_won:
		return
	var alpha: Infected = find_alpha()
	if alpha == null:
		return
	if _seen != alpha:
		_seen = alpha
		HealthComponent.of(alpha).died.connect(_on_alpha_died)
	if alpha.state == Infected.State.DORMANT or _is_somebody_here():
		_alone_seconds = 0.0
		return
	_alone_seconds += delta
	if _alone_seconds >= _tuning.number("roost.reset_seconds"):
		_alone_seconds = 0.0
		reset()


## The living one, or null.
func find_alpha() -> Infected:
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and infected.def_id == ALPHA and infected.state != Infected.State.DEAD:
			return infected
	return null


func reset() -> void:
	var alpha: Infected = find_alpha()
	if alpha == null:
		return
	for child: Infected in RoostAlphaBehaviour.young_in(get_tree()):
		(child.get_node("Saveable") as Saveable).mark_destroyed()
		child.queue_free()
	var health: HealthComponent = HealthComponent.of(alpha)
	health.heal(health.max_health)
	alpha.global_position = global_position
	alpha.home = global_position
	alpha.set_state(Infected.State.DORMANT)


func _is_somebody_here() -> bool:
	for node: Node in get_tree().get_nodes_in_group(Groups.PLAYER):
		var player: Node2D = node as Node2D
		if player == null or LevelBody.level_of(player) != LevelBody.level_of(self):
			continue
		if deck.grow(Units.m(MARGIN_M)).has_point(player.global_position):
			return true
	return false


## The young do not outlive it, and what it has hoarded lies where it fell.
func _on_alpha_died(_info: DamageInfo) -> void:
	is_won = true
	var level: Layers.Level = LevelBody.level_of(self)
	for child: Infected in RoostAlphaBehaviour.young_in(get_tree()):
		HealthComponent.of(child).apply_damage(DamageInfo.create(10000.0, DamageInfo.FALL))
	var rewards: Dictionary = _tuning.table("roost.rewards")
	var turn: float = 0.0
	for item: String in rewards:
		turn += TAU / rewards.size()
		var stack: ItemStack = ItemStack.create(StringName(item), int(rewards[item] as float))
		var at: Vector2 = _seen.global_position + Vector2.from_angle(turn) * Units.m(0.8)
		ItemPickup.spawn.call_deferred(WorldRoot.current(get_tree()), stack, at, level)
	Events.progress.experience_gained.emit(&"agility", _tuning.number("roost.experience"))
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests != null:
		quests.set_flag(FLAG)


func save_state() -> Dictionary:
	return {"won": is_won}


func load_state(state: Dictionary) -> void:
	is_won = state.get("won", false) as bool
