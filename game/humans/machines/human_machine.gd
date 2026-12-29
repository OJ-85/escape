class_name HumanMachine
extends HumanUnit
## A machine that watches for one side: turret, searchlight or drone. It has a lamp for the
## dark, says over the radio where it sees somebody, and stops when its power is cut.

signal alert_changed(alert: Alert)

enum Alert { CALM, SUSPICIOUS, CERTAIN }

## Without power it neither sees nor moves. For generators, switches and quests.
var is_powered: bool = true:
	set = _set_powered
var alert: Alert = Alert.CALM
var lamp: WorldLight = null

var _tuning: TuningTable = Content.tuning(&"humans")
var _think_seconds: float = 0.0
var _until_report: float = 0.0
var _until_lamp: float = 0.0
var _corpse_seconds: float = 0.0
var _voice: int = AudioService.NO_VOICE

@onready var look: HumanMachineLook = $Look


func _ready() -> void:
	super()
	health.modifiers.append(_resist)


func apply_def() -> void:
	super()
	($WeaponShooter as WeaponShooter).team = def.team
	if not traits.lamp.is_empty() and lamp == null:
		lamp = WorldLight.new()
		lamp.radius_m = traits.lamp["radius_m"] as float
		lamp.cone_degrees = traits.lamp["cone_degrees"] as float
		lamp.brightness = traits.lamp["brightness"] as float
		lamp.edge_degrees = 6.0
		lamp.position.x = Units.m(def.radius_m)
		lamp.enabled = false
		add_child(lamp)
	look.colour = def.colour
	_show_alert()
	_hum(is_powered)


func advance(delta: float) -> void:
	if health.is_dead():
		_corpse_seconds -= delta
		if _corpse_seconds <= 0.0:
			queue_free()
		return
	_until_lamp -= delta
	if _until_lamp <= 0.0:
		_until_lamp = _tuning.number("machine.lamp_check_s")
		_switch_lamp()
	if not is_powered:
		return
	_think_seconds += delta
	if _think_seconds >= _tuning.number("think_seconds"):
		_look_around(_think_seconds)
		_think_seconds = 0.0
	_until_report -= delta
	if alert == Alert.CERTAIN and senses.sees_target and _until_report <= 0.0:
		_until_report = _tuning.number("machine.report_s")
		system.raise_alarm(self)
	_work(delta)


## The mates of a drone know where to look, and turn there.
func warn(target: Node2D, at: Vector2) -> void:
	if is_powered and not senses.is_certain():
		senses.alert_to(target, at)


## Whether its lamp is what lights a place.
func lights_up(point: Vector2) -> bool:
	return (
		lamp != null
		and lamp.enabled
		and lamp.strength_at(point) >= _tuning.number("machine.lit_at")
	)


## Turns to where it sees furthest. A map says where a machine stands and not where it looks.
func face_open() -> void:
	var most: float = -1.0
	for index: int in 16:
		var angle: float = TAU * index / 16.0
		var gap: float = clear_distance(angle, def.sight_range_m)
		if gap > most:
			most = gap
			global_rotation = angle


## How far it is to the next wall, up to a limit.
func clear_distance(angle: float, limit_m: float) -> float:
	var from: Vector2 = global_position
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from,
		from + Vector2.from_angle(angle) * Units.m(limit_m),
		Layers.bit(Layers.Category.SOLID, level())
	)
	var found: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return Units.m(limit_m) if found.is_empty() else from.distance_to(found["position"] as Vector2)


## What it does in every physics frame while it has power.
func _work(_delta: float) -> void:
	pass


func _look_around(delta: float) -> void:
	# It may have been told, and not see anybody itself.
	var was_certain: bool = senses.is_certain()
	if traits.needs_lamp and not _is_lamp_on_target():
		# It is blind outside its beam. What it knew fades as if the target were hidden.
		senses.look_away(delta)
	else:
		senses.look(delta)
	var now: Alert = Alert.CALM
	if senses.awareness > 0.0 and senses.valid_target() != null:
		now = Alert.SUSPICIOUS
		if was_certain or senses.is_certain() or alert == Alert.CERTAIN:
			now = Alert.CERTAIN
	if now == alert:
		return
	var before: Alert = alert
	alert = now
	_show_alert()
	alert_changed.emit(alert)
	if alert == Alert.CERTAIN:
		play(def.sound_notice)
		_until_report = traits.call_seconds
	_report_hunt(before)


func _is_lamp_on_target() -> bool:
	for foe: Node2D in system.foes_of(self):
		if lights_up(foe.global_position):
			return true
	return false


func _report_hunt(before: Alert) -> void:
	var prey: Node2D = senses.valid_target()
	if prey == null or not prey.is_in_group(Groups.PLAYER):
		return
	if alert == Alert.CERTAIN:
		Events.senses.player_noticed.emit(self)
	elif before == Alert.CERTAIN:
		Events.senses.player_lost.emit(self)


## The lamp takes the colour of the eye, which nobody can see in the dark behind its glare.
func _show_alert() -> void:
	look.show_alert(alert)
	if lamp != null:
		lamp.color = Color.WHITE.lerp(HumanMachineLook.EYES[alert], 0.55)


func _switch_lamp() -> void:
	if lamp == null:
		return
	var around: float = LightingSystem.current(get_tree()).ambient_exposure(
		global_position, level()
	)
	lamp.enabled = is_powered and around < _tuning.number("machine.lamp_below")
	look.is_lit = lamp.enabled


func _hum(is_on: bool) -> void:
	Services.audio.stop(_voice, 0.4)
	_voice = AudioService.NO_VOICE
	if is_on and traits.hum != &"":
		_voice = Services.audio.play_on(traits.hum, self)


func _set_powered(value: bool) -> void:
	var was_powered: bool = is_powered
	is_powered = value
	if not is_node_ready() or value == was_powered:
		return
	_hum(value)
	if value:
		return
	if not health.is_dead():
		play(&"sfx.machine.switch_off")
	var before: Alert = alert
	alert = Alert.CALM
	_show_alert()
	_report_hunt(before)
	senses.forget()
	if lamp != null:
		lamp.enabled = false


func _resist(info: DamageInfo) -> void:
	info.amount *= traits.resistance.get(String(info.type), 1.0) as float


func _on_died(info: DamageInfo) -> void:
	super(info)
	is_powered = false
	velocity = Vector2.ZERO
	_corpse_seconds = _tuning.number("corpse_s")
	look.break_down()
	play(&"sfx.machine.broken")
	HumanDrops.leave(self, true)


func save_state() -> Dictionary:
	var data: Dictionary = super()
	data["powered"] = is_powered
	return data


func load_state(data: Dictionary) -> void:
	super(data)
	is_powered = data["powered"] as bool
