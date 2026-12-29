class_name IndustrialValve
extends IndustrialThing
## A `gas_valve line=<name> [open=yes]` marker: opens and closes every leak on its line.

const TURN_SECONDS: float = 0.5

var line: StringName = &""

var _interactable: Interactable = null
var _noise: NoiseEmitter = NoiseEmitter.new()


func _init() -> void:
	super()
	_interactable = add_interactable(&"industrial.valve.open", 0.0)
	_noise.team = Groups.PLAYER
	add_child(_noise)


func map_setup(from: MapMarker) -> void:
	super(from)
	line = StringName(from.text("line"))


func _ready() -> void:
	_interactable.hold_seconds = _tuning.number("gas.valve_seconds")
	_interactable.interacted.connect(func(_actor: Node) -> void: turn())
	show_sprite(&"sprite.stacks.valve")
	_sprite.rotation = _angle()


func _process(delta: float) -> void:
	_interactable.prompt_key = (
		&"industrial.valve.close" if plant.is_open(line) else &"industrial.valve.open"
	)
	_sprite.rotation = move_toward(_sprite.rotation, _angle(), delta * PI / TURN_SECONDS)


func turn() -> void:
	var is_open: bool = plant.turn(line)
	_noise.emit_noise(&"noise.industrial.valve")
	Services.audio.play_at(&"sfx.industrial.valve", global_position, level())
	IndustrialEvents.bus().valve_turned.emit(marker.location.location_id, line, is_open)


func _angle() -> float:
	return PI if plant.is_open(line) else 0.0
