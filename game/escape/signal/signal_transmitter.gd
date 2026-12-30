class_name SignalTransmitter
extends StaticBody2D
## The transmitter of Channel 9, a `signal_transmitter` on the map. During the siege the infected
## come for it. The player starts it, puts the reels on and mends it.

enum Task { NONE, START, LOAD, MEND, REBUILD }

const GROUP: StringName = &"signal_transmitter"
const COLOURS: Dictionary[bool, Color] = {true: Color(1.0, 0.45, 0.3), false: Color(0.5, 0.7, 1.0)}

var health: HealthComponent = null

var _tuning: TuningTable = Content.tuning(&"signal")
var _until_hum: float = 0.0
var _sign: AccessPowerSign = null

@onready var _interactable: Interactable = $Interactable
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _pilot: WorldLight = $Pilot


static func current(tree: SceneTree) -> SignalTransmitter:
	return tree.get_first_node_in_group(GROUP) as SignalTransmitter


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	health = $Health as HealthComponent
	health.max_health = _tuning.number("transmitter.health")
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	for offset: float in [-0.5, 0.5]:
		var rack: Sprite2D = Assets.sprite(&"sprite.stacks.server_rack")
		rack.position.y = offset * Units.PER_METRE
		rack.light_mask = Layers.light_bit(LevelBody.level_of(self))
		$Visual.add_child(rack)
	_interactable.condition = func(_actor: Node) -> bool: return task() != Task.NONE
	_interactable.interacted.connect(_on_interacted)
	_sign = AccessPowerSign.new()
	_sign.position = _pilot.position
	add_child(_sign)
	_process(0.0)


func _process(delta: float) -> void:
	var system: SignalSystem = _system()
	var is_live: bool = system != null and system.is_on_air()
	_hurtbox.enabled = system != null and system.is_siege()
	_pilot.enabled = is_live or (system != null and system.has_power())
	_pilot.color = COLOURS[is_live]
	_sign.visible = _pilot.enabled
	_sign.colour = _pilot.color
	_sign.is_on = is_live
	var now: Task = task()
	if now != Task.NONE:
		var word: String = (Task.keys()[now] as String).to_lower()
		_interactable.prompt_key = StringName("signal.use." + word)
		_interactable.hold_seconds = _tuning.number("transmitter.%s_seconds" % word)
	_until_hum -= delta
	if is_live and _until_hum <= 0.0:
		_until_hum = _tuning.number("transmitter.hum_seconds")
		Services.audio.play_at(&"sfx.signal.hum", global_position, LevelBody.level_of(self))


## Whether the infected still have a reason to come for it.
func is_wanted() -> bool:
	return _hurtbox.enabled and not health.is_dead()


## What the player can do here now, the most urgent first.
func task() -> Task:
	var system: SignalSystem = _system()
	if system == null:
		return Task.NONE
	if system.waits_for_start():
		return Task.START
	if not system.is_siege():
		return Task.NONE
	if health.is_dead():
		return Task.REBUILD
	if not system.broadcast.is_loaded and not system.broadcast.is_sent():
		return Task.LOAD
	if health.health < health.max_health * _tuning.number("transmitter.mend_below"):
		return Task.MEND
	return Task.NONE


## Back to new for another try.
func restore() -> void:
	health.revive(health.max_health)


func save_state() -> Dictionary:
	return {"health": health.health}


func load_state(state: Dictionary) -> void:
	health.health = state["health"] as float


func _system() -> SignalSystem:
	return SignalSystem.current(get_tree())


func _on_interacted(actor: Node) -> void:
	match task():
		Task.START:
			_system().start()
		Task.LOAD:
			_system().load_reel()
		Task.MEND:
			_mend(actor, false)
		Task.REBUILD:
			_mend(actor, true)


## Spare parts make it hold longer. Without any it is still mended, only worse, so that nobody
## stands helpless in front of it.
func _mend(actor: Node, from_scratch: bool) -> void:
	var word: String = "rebuild" if from_scratch else "mend"
	var inventory: InventoryComponent = InventoryComponent.of(actor)
	var item: StringName = &"item.electronics" if from_scratch else &"item.scrap"
	var has_parts: bool = inventory != null and inventory.spend(item, 1)
	var share: float = _tuning.number("transmitter.%s_share" % word)
	if not has_parts:
		share *= _tuning.number("transmitter.without_parts")
		Events.ui.toast_requested.emit(&"signal.toast.no_" + word, {})
	if from_scratch:
		health.revive(health.max_health * share)
	else:
		health.heal(health.max_health * share)
	Services.audio.play_at(&"sfx.hideout.hammer", global_position, LevelBody.level_of(self))


func _on_damaged(_info: DamageInfo) -> void:
	Services.audio.play_at(&"sfx.signal.struck", global_position, LevelBody.level_of(self))


func _on_died(_info: DamageInfo) -> void:
	var level: Layers.Level = LevelBody.level_of(self)
	Events.fx.effect_requested.emit(&"fx.sparks", global_position, level, {})
	Services.audio.play_at(&"sfx.dens.trip", global_position, level)
	Events.ui.toast_requested.emit(&"signal.toast.broken", {})
