class_name HideoutBed
extends Node2D
## A `rest` marker of a map. Sleeping skips time and saves the run. It never skips an attack:
## the clock stops at the minute of each wave and event of the night, and a wave wakes the
## sleeper while it is still on its way to the house.

const GROUP: StringName = &"hideout_bed"
## Keeps the clock moving when rounding leaves it a hair before a planned minute.
const LEAST_STEP: float = 0.01

var is_sleeping: bool = false

var _hideout_id: StringName = &""
var _needs_claim: bool = false
var _sleeper: Node2D = null
## Somebody hurt who lies down by day gets up when they are well, with the rest of the day left.
var _is_rest: bool = false
var _minutes_left: float = 0.0
## Adds up over a night that is interrupted.
var _hours_slept: float = 0.0
var _slept_on_day: int = 0
var _until_step: float = 0.0
var _shade: ColorRect = null
var _tuning: TuningTable = Content.tuning(&"hideout")

@onready var _interactable: Interactable = $Interactable


func map_setup(marker: MapMarker) -> void:
	_hideout_id = HideoutArea.id_for(marker.location)
	_needs_claim = not marker.location.markers(HideoutArea.TYPE).is_empty()


func _ready() -> void:
	add_to_group(GROUP)
	add_child(Assets.sprite(&"sprite.world.bed"))
	_interactable.hold_seconds = _tuning.number("sleep.hold_seconds")
	_interactable.interacted.connect(_on_interacted)
	NightDirector.events().event_started.connect(_on_night_event)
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
	if not _may_sleep_at_night() and GameClock.phase() in [GameClock.DUSK, GameClock.NIGHT]:
		return &"hideout.bed.not_at_night"
	return system.rest_problem(global_position, LevelBody.level_of(self))


func _process(delta: float) -> void:
	var until: String = "evening" if _is_day() else "morning"
	if _is_day() and _health_share(get_tree().get_first_node_in_group(Groups.PLAYER)) < 1.0:
		until = "healed"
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
		_wake_up()
		return
	if _minutes_left <= 0.0 or _is_rest and _health_share(_sleeper) >= 1.0:
		_wake_rested()
		return
	_until_step -= delta
	if _until_step <= 0.0:
		var step: float = _next_step()
		_until_step = _tuning.number("sleep.seconds_per_hour") * step / 60.0
		_minutes_left -= step
		_hours_slept += step / 60.0
		_mend(step / 60.0)
		GameClock.advance(step)


## In-game minutes to skip now: to the next full hour, because a night is planned when it
## begins, or to the next thing that the night has planned.
func _next_step() -> float:
	var step: float = minf(_minutes_left, 60.0 - fposmod(GameClock.total_minutes(), 60.0))
	var director: NightDirector = NightDirector.current(get_tree())
	if director != null:
		step = minf(step, director.minutes_to_next())
	return maxf(step, LEAST_STEP)


func _on_interacted(actor: Node) -> void:
	if is_sleeping:
		return
	var threat: StringName = problem()
	if threat != &"":
		Events.ui.toast_requested.emit(threat, {})
		return
	is_sleeping = true
	_sleeper = actor as Node2D
	if _slept_on_day != GameClock.day():
		_hours_slept = 0.0
	_slept_on_day = GameClock.day()
	_until_step = 0.0
	HideoutSystem.current(get_tree()).note_bed(_hideout_id, global_position)
	var target: float = _tuning.number("sleep.evening_hour" if _is_day() else "sleep.morning_hour")
	_minutes_left = fposmod(target - GameClock.hour(), GameClock.HOURS) * 60.0
	_is_rest = _is_day() and _health_share(_sleeper) < 1.0


## A whole night makes up for most wounds, so that a bad day does not ruin the next one.
func _mend(hours: float) -> void:
	var health: HealthComponent = HealthComponent.of(_sleeper)
	if health != null:
		health.heal(health.max_health * _tuning.number("sleep.healed_per_hour") * hours)


static func _health_share(who: Node) -> float:
	var health: HealthComponent = HealthComponent.of(who) if who != null else null
	return health.health / health.max_health if health != null else 1.0


func _wake_rested() -> void:
	is_sleeping = false
	HideoutSystem.current(get_tree()).note_sleep(_hideout_id, global_position, _hours_slept)
	_hours_slept = 0.0
	Events.ui.toast_requested.emit(&"hideout.bed.rested", {})


## The rest of the night can still be slept through, once it is quiet again.
func _wake_up() -> void:
	is_sleeping = false
	Events.ui.toast_requested.emit(&"hideout.bed.woken", {})


func _on_night_event(_event: StringName) -> void:
	if is_sleeping:
		_wake_up()


func _may_sleep_at_night() -> bool:
	return _tuning.number("sleep.at_night") > 0.0


func _is_day() -> bool:
	return GameClock.phase() == GameClock.DAY
