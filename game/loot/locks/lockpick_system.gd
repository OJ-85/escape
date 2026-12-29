class_name LockpickSystem
extends Node
## Lets the player pick the lock of a door or a container while the world goes on around them.
## A world system.
##
## Good timing costs nothing. A lockpick breaks after a few slips. Without the timing, which is
## a setting, the lock opens by itself after a while and costs one lockpick.

const GROUP: StringName = &"loot_lockpicking"
const LOCKPICK: StringName = &"item.lockpick"
const SIMPLE: String = "simple"
const TIMING: StringName = &"setting.accessibility.lock_timing"

## The lock being picked, or null.
var attempt: LockAttempt = null

## A MapDoor or a LootContainer.
var _thing: MapThing = null
var _player: Node2D = null
var _from: Vector2 = Vector2.ZERO
## The press that started it must not also try the first pin.
var _is_released: bool = false
var _steady_left: float = 0.0
var _tuning: TuningTable = Content.tuning(&"loot")


static func current(tree: SceneTree) -> LockpickSystem:
	return tree.get_first_node_in_group(GROUP) as LockpickSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	(Events.domain(&"world_map") as WorldMapEvents).unlock_requested.connect(_on_unlock_requested)
	Events.combat.entity_damaged.connect(_on_entity_damaged)


func _physics_process(delta: float) -> void:
	if not is_picking():
		if _thing != null and not Input.is_action_pressed(&"interact"):
			_let_go()
		return
	if not _can_go_on():
		stop()
		return
	if not is_timed():
		_steady_left -= delta
		if _steady_left <= 0.0:
			_steady_left = _tuning.number("lock.steady_seconds_per_pin")
			_follow_up(attempt.set_pin())
		return
	attempt.advance(delta)
	if not Input.is_action_pressed(&"interact"):
		_is_released = true
	elif _is_released:
		_is_released = false
		_follow_up(attempt.try_pin())


func is_picking() -> bool:
	return attempt != null


## Whether pins have to be set at the right moment.
func is_timed() -> bool:
	return Settings.is_on(TIMING)


## The door or container being worked on, or null.
func thing() -> MapThing:
	return _thing if is_instance_valid(_thing) else null


## Gives up. The pins fall back.
func stop() -> void:
	attempt = null
	_player = null
	if thing() != null:
		_thing.interactable.enabled = false


## It can be used again. Waits for the button, or the last press would also open it.
func _let_go() -> void:
	if thing() != null:
		var door: MapDoor = _thing as MapDoor
		_thing.interactable.enabled = door == null or not door.is_broken
	_thing = null


func _on_unlock_requested(locked: Node, actor: Node) -> void:
	var door: MapDoor = locked as MapDoor
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	if door == null or door.marker == null or inventory == null:
		return
	var key: StringName = StringName(door.marker.text("key"))
	if door.marker.text("lock") == SIMPLE and (key == &"" or inventory.count_of(key) == 0):
		try_on(door, actor)


## Starts on the lock of a door or a container. Returns false when the actor cannot.
func try_on(locked: MapThing, actor: Node) -> bool:
	if is_picking() or not actor.is_in_group(Groups.PLAYER) or not _is_locked(locked):
		return false
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	if inventory == null or inventory.count_of(LOCKPICK) == 0:
		return false
	_let_go()
	_thing = locked
	_player = actor as Node2D
	_from = _player.global_position
	_is_released = false
	_steady_left = _tuning.number("lock.steady_seconds_per_pin")
	attempt = LockAttempt.new(locked.marker.save_id)
	# Otherwise every press would also rattle at the lock.
	_thing.interactable.enabled = false
	return true


static func _is_locked(what: MapThing) -> bool:
	if what is MapDoor:
		return (what as MapDoor).is_locked
	return what is LootContainer and (what as LootContainer).is_locked


func _unlock() -> void:
	if _thing is MapDoor:
		(_thing as MapDoor).unlock()
	else:
		(_thing as LootContainer).unlock()


func _follow_up(result: LockAttempt.Result) -> void:
	match result:
		LockAttempt.Result.SET:
			_make_noise(&"noise.loot.lock_pin")
		LockAttempt.Result.OPEN:
			_make_noise(&"noise.loot.lock_pin")
			if not is_timed():
				InventoryComponent.of(_player).spend(LOCKPICK, 1)
			_unlock()
			var level: Layers.Level = LevelBody.level_of(_thing)
			Services.audio.play_at(&"sfx.loot.lock_open", _thing.global_position, level)
			_toast(&"loot.lock.open")
			stop()
		LockAttempt.Result.SLIP:
			_make_noise(&"noise.loot.lock_slip")
		LockAttempt.Result.BROKE:
			_make_noise(&"noise.loot.lock_slip")
			_break_one()


func _break_one() -> void:
	var inventory: InventoryComponent = InventoryComponent.of(_player)
	inventory.spend(LOCKPICK, 1)
	if inventory.count_of(LOCKPICK) > 0:
		_toast(&"loot.lock.broken")
		return
	_toast(&"loot.lock.none_left")
	stop()


## It may be opened or broken by somebody else, and the player may walk away or drop
## the lockpicks.
func _can_go_on() -> bool:
	if thing() == null or not is_instance_valid(_player) or not _is_locked(_thing):
		return false
	if not _thing.is_inside_tree() or HealthComponent.of(_player).is_dead():
		return false
	if _player.global_position.distance_to(_from) > Units.m(_tuning.number("lock.leave_m")):
		return false
	return InventoryComponent.of(_player).count_of(LOCKPICK) > 0


func _make_noise(id: StringName) -> void:
	var emitter: NoiseEmitter = NoiseEmitter.of(_player)
	if emitter != null:
		emitter.emit_noise(id)


func _toast(key: StringName) -> void:
	Events.ui.toast_requested.emit(key, {})


func _on_entity_damaged(entity: Node, _info: DamageInfo) -> void:
	if is_picking() and entity == _player:
		stop()
