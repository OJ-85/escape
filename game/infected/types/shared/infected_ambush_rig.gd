class_name InfectedAmbushRig
extends InfectedTypeRig
## The rig of a type that lies in wait. While it hides it cannot be seen, unless light falls on
## it. The definition's param `reveal_exposure` says how much.

## How much of it shows in the dark while it hides.
@export_range(0.0, 1.0) var hint: float = 0.0
@export var fade_seconds: float = 0.2
## Drawn over everybody's heads while it hides.
@export var hides_above: bool = false

var _is_waiting: bool = false
var _infected: Infected = null


func _ready() -> void:
	super()
	_infected = get_parent() as Infected


func show_state(state: int) -> void:
	super(state)
	var was_waiting: bool = _is_waiting
	_is_waiting = state == Infected.State.DORMANT
	z_index = 40 if _is_waiting and hides_above else 0
	if _is_waiting and not was_waiting and _infected != null:
		modulate.a = _wanted()


func _process(delta: float) -> void:
	super(delta)
	if _infected != null:
		modulate.a = move_toward(modulate.a, _wanted(), delta / fade_seconds)


func is_lit() -> bool:
	# Measures one that has only just appeared, or it would flash up for a moment.
	var exposure: float = SensesSystem.current(get_tree()).exposure_of(_infected)
	return exposure >= _infected.def.param("reveal_exposure")


func _wanted() -> float:
	return 1.0 if not _is_waiting or is_lit() else hint
