class_name HideoutBed
extends Node2D
## A `rest` marker of a map. Sleeping skips time, hour by hour so that the night can still
## interrupt it, and saves the run.

var is_sleeping: bool = false

var _hideout_id: StringName = &""
var _needs_claim: bool = false
var _sleeper: Node2D = null
var _minutes_left: float = 0.0
var _hours_slept: float = 0.0
var _until_hour: float = 0.0
var _shade: ColorRect = null
var _tuning: TuningTable = Content.tuning(&"hideout")

@onready var _interactable: Interactable = $Interactable


func map_setup(marker: MapMarker) -> void:
	_hideout_id = HideoutArea.id_for(marker.location)
	_needs_claim = not marker.location.markers(HideoutArea.TYPE).is_empty()


func _ready() -> void:
	add_child(Assets.sprite(&"sprite.world.bed"))
	_interactable.hold_seconds = _tuning.number("sleep.hold_seconds")
	_interactable.interacted.connect(_on_interacted)
	_shade = ColorRect.new()
	_shade.color = Color.BLACK
	_shade.modulate.a = 0.0
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	$Shade.add_child(_shade)


## Why nobody can sleep here now, as a text key, or empty.
func problem() -> StringName:
	var system: HideoutSystem = HideoutSystem.current(get_tree())
	if _needs_claim and not system.state_of(_hideout_id).is_claimed:
		return &"hideout.bed.not_claimed"
	return system.rest_problem(global_position, LevelBody.level_of(self))


func _process(delta: float) -> void:
	var until: String = "evening" if _is_day() else "morning"
	_interactable.prompt_key = StringName("hideout.bed.until_" + until)
	var shade: float = _tuning.number("sleep.shade") if is_sleeping else 0.0
	_shade.modulate.a = move_toward(_shade.modulate.a, shade, delta * 4.0)


func _physics_process(delta: float) -> void:
	if not is_sleeping:
		return
	var reach: float = Units.m(_tuning.number("sleep.get_up_m"))
	if (
		not is_instance_valid(_sleeper)
		or _sleeper.global_position.distance_to(global_position) > reach
	):
		is_sleeping = false
		return
	var threat: StringName = problem()
	if threat != &"":
		is_sleeping = false
		Events.ui.toast_requested.emit(&"hideout.bed.woken", {})
		return
	if _minutes_left <= 0.0:
		_wake_rested()
		return
	_until_hour -= delta
	if _until_hour <= 0.0:
		_until_hour = _tuning.number("sleep.seconds_per_hour")
		var step: float = minf(_minutes_left, 60.0)
		_minutes_left -= step
		_hours_slept += step / 60.0
		_mend(step / 60.0)
		GameClock.advance(step)


func _on_interacted(actor: Node) -> void:
	if is_sleeping:
		return
	var threat: StringName = problem()
	if threat != &"":
		Events.ui.toast_requested.emit(threat, {})
		return
	is_sleeping = true
	_sleeper = actor as Node2D
	_hours_slept = 0.0
	_until_hour = _tuning.number("sleep.seconds_per_hour")
	var target: float = _tuning.number("sleep.evening_hour" if _is_day() else "sleep.morning_hour")
	_minutes_left = fposmod(target - GameClock.hour(), GameClock.HOURS) * 60.0


## A whole night makes up for most wounds, so that a bad day does not ruin the next one.
func _mend(hours: float) -> void:
	var health: HealthComponent = HealthComponent.of(_sleeper)
	if health != null:
		health.heal(health.max_health * _tuning.number("sleep.healed_per_hour") * hours)


func _wake_rested() -> void:
	is_sleeping = false
	HideoutSystem.current(get_tree()).note_sleep(_hideout_id, global_position, _hours_slept)
	Events.ui.toast_requested.emit(&"hideout.bed.rested", {})


func _is_day() -> bool:
	return GameClock.phase() == GameClock.DAY
