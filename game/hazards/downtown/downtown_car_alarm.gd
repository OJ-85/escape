class_name DowntownCarAlarm
extends Node2D
## A `car_alarm` marker: the car north of it, three cells deep, still has its alarm on. Whoever
## brushes past in a hurry, or makes a loud noise close by, sets it off, and it calls everything
## in the street until its battery is flat. With patience the battery comes out. Without, a
## bottle thrown at it makes a fine lure.

enum State { ARMED, RINGING, DEAD }

const GROUP: StringName = &"car_alarms"
const CAR_CELLS: Vector2 = Vector2(5, 3)
const REACH: float = 24.0
const BLINK_SECONDS: float = 1.4
const LED: Color = Color(1.0, 0.14, 0.1)
const FLASH: Color = Color(1.0, 0.62, 0.2)

var state: State = State.ARMED

var _left: float = 0.0
var _until_honk: float = 0.0
var _time: float = 0.0
var _saveable: Saveable = Saveable.new()
var _noise: NoiseEmitter = NoiseEmitter.new()
var _interactable: Interactable = Interactable.new()
var _light: WorldLight = WorldLight.new()
var _tuning: TuningTable = Content.tuning(&"brennock")


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	add_child(_saveable)
	_interactable.prompt_key = &"brennock.car_alarm.disarm"
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = REACH
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	_interactable.add_child(shape)
	add_child(_interactable)
	add_child(_noise)
	_light.position = car_middle()
	_light.color = FLASH
	_light.casts_shadow = false
	_light.visible = false
	add_child(_light)


## From the marker to the middle of the car.
static func car_middle() -> Vector2:
	return Vector2(0, -2) * Units.PER_METRE


func map_setup(marker: MapMarker) -> void:
	_saveable.save_id = marker.save_id


func _ready() -> void:
	add_to_group(GROUP)
	_light.radius_m = _tuning.number("car_alarm.light_m")
	_interactable.hold_seconds = _tuning.number("car_alarm.disarm_seconds")
	_interactable.condition = func(_actor: Node) -> bool: return state != State.DEAD
	_interactable.interacted.connect(disarm)
	Events.senses.noise_emitted.connect(_on_noise)


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if state == State.ARMED:
		for node: Node in get_tree().get_nodes_in_group(Groups.PLAYER):
			if _is_bumped_by(node as PlayerController):
				ring()
	elif state == State.RINGING:
		_left -= delta
		_until_honk -= delta
		_light.visible = AccessFlash.is_calm() or fmod(_time, 0.6) < 0.3
		if _until_honk <= 0.0:
			_until_honk = _tuning.number("car_alarm.every_seconds")
			_noise.emit_noise(&"noise.brennock.car_alarm")
			Services.audio.play_at(&"sfx.brennock.car_alarm", _middle(), level())
		if _left <= 0.0:
			_die()


func level() -> Layers.Level:
	return LevelBody.level_of(self)


func ring() -> void:
	if state != State.ARMED:
		return
	state = State.RINGING
	_left = _tuning.number("car_alarm.ring_seconds")
	_until_honk = 0.0


func disarm(actor: Node) -> void:
	if state == State.DEAD:
		return
	# After the noise there is nothing left in it.
	if state == State.ARMED:
		var stack: ItemStack = ItemStack.create(&"item.battery", 1)
		var inventory: InventoryComponent = InventoryComponent.of(actor)
		if inventory == null or inventory.pick_up(stack) > 0:
			ItemPickup.spawn(WorldRoot.current(get_tree()), stack, global_position, level())
	_die()


## How close a noise has to be to shake the car: a share of how far it carries.
static func shakes(noise: NoiseEvent, distance: float, share: float) -> bool:
	return distance <= Units.m(noise.radius_m) * share


func _die() -> void:
	state = State.DEAD
	_light.visible = false


func _middle() -> Vector2:
	return global_position + car_middle()


## From the car's side, 0 inside it.
func _distance_to(point: Vector2) -> float:
	var half: Vector2 = CAR_CELLS * Units.PER_METRE / 2.0
	var offset: Vector2 = (point - _middle()).abs() - half
	return offset.max(Vector2.ZERO).length()


func _is_bumped_by(player: PlayerController) -> bool:
	if player == null or LevelBody.level_of(player) != level():
		return false
	if _distance_to(player.global_position) > Units.m(_tuning.number("car_alarm.touch_m")):
		return false
	var moves: TraversalComponent = TraversalComponent.of(player)
	var is_climbing_over: bool = moves != null and moves.is_moving()
	return is_climbing_over or player.motor.gait not in DowntownWeakRoof.SAFE


func _on_noise(noise: NoiseEvent) -> void:
	if state != State.ARMED or noise.level != level():
		return
	# Steps never do it, or nobody could sneak by.
	if noise.radius_m < _tuning.number("car_alarm.shake_least_m"):
		return
	if shakes(noise, _distance_to(noise.position), _tuning.number("car_alarm.shake_share")):
		# Not in the middle of the noise that everybody is still listening to.
		ring.call_deferred()


func save_state() -> Dictionary:
	return {"state": state, "left": _left}


func load_state(saved: Dictionary) -> void:
	state = int(saved.get("state", 0.0) as float) as State
	_left = saved.get("left", 0.0) as float


## The little red light behind the windscreen, which tells an armed car from a dead one.
func _draw() -> void:
	if state == State.ARMED and fmod(_time, BLINK_SECONDS) < 0.25:
		draw_circle(car_middle() + Vector2(34, 0), 7.0, Color(LED, 0.3))
		draw_circle(car_middle() + Vector2(34, 0), 2.5, LED)
