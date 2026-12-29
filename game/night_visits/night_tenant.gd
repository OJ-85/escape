extends NightEvent
## One infected comes home. It walks to the door, stands there and knocks, because its hand still
## remembers. It carries something. It is as dangerous as any other once it sees the player.

const NEAR_M: float = 2.5
const ORDERS_SECONDS: float = 8.0

var _tenant: Infected = null
var _step: NightDoorstep = null
var _until_knock: float = 0.0
var _until_orders: float = 0.0
var _seconds: float = 0.0


func begin() -> bool:
	_step = NightDoorstep.of_home(NightSiege.home_around(director.player()))
	if _step == null:
		return false
	var at: Vector2 = director.entry_finder().find(_step.outside, director.random())
	if at == NightEntry.NOWHERE:
		return false
	# Not through the director, whose orders would have it break the door down.
	_tenant = InfectedSystem.current(director.get_tree()).spawn(
		StringName(def.params["enemy"] as String), at, _step.level()
	)
	EncounterStage.forget_in_saves(_tenant)
	Events.combat.entity_died.connect(_on_entity_died)
	return true


func tick(delta: float) -> void:
	_seconds += delta
	if not is_instance_valid(_tenant) or not _step.is_standing():
		end()
		return
	if _seconds >= def.param("lasts_seconds"):
		end()
		return
	_until_knock -= delta
	_until_orders -= delta
	var is_near: bool = _tenant.global_position.distance_to(_step.outside) <= Units.m(NEAR_M)
	if not is_near and _until_orders <= 0.0:
		_until_orders = ORDERS_SECONDS
		if _tenant.state in [Infected.State.IDLE, Infected.State.INVESTIGATE]:
			_tenant.behaviour.investigate(_step.outside)
	if _until_knock > 0.0 or not is_near:
		return
	_until_knock = def.param("every_seconds")
	Services.audio.play_at(&"sfx.world.knock", _step.door.global_position, _step.level())
	var line: StringName = StringName(def.params["line_key"] as String)
	Events.ui.subtitle_requested.emit(&"", line, NpcRadio.reading_seconds(line))


func finish() -> void:
	if Events.combat.entity_died.is_connected(_on_entity_died):
		Events.combat.entity_died.disconnect(_on_entity_died)
	# In sight it stays, and is one of many from now on.
	if is_instance_valid(_tenant) and not HealthComponent.of(_tenant).is_dead():
		if director.entry_finder().is_hidden(_tenant.global_position):
			_tenant.queue_free()


func _on_entity_died(entity: Node, _info: DamageInfo) -> void:
	if entity != _tenant:
		return
	var items: Dictionary = def.params["items"]
	for id: String in items:
		ItemPickup.spawn(
			WorldRoot.current(director.get_tree()),
			ItemStack.create(StringName(id), int(items[id] as float)),
			_tenant.global_position,
			LevelBody.level_of(_tenant)
		)
	end()
