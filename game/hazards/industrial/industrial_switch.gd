class_name IndustrialSwitch
extends IndustrialThing
## A `power_switch circuit=<name> [on=yes]` marker. Feeds what hangs on its circuit. The plant of
## a location feeds only a few circuits at once; one more trips them all.

const LIT: Color = Color(0.55, 1.0, 0.5)
const DARK: Color = Color(1.0, 0.45, 0.2)

var circuit: StringName = &""

var _interactable: Interactable = null
var _noise: NoiseEmitter = NoiseEmitter.new()
var _pilot: WorldLight = WorldLight.new()
var _sign: AccessPowerSign = null


func _init() -> void:
	super()
	_interactable = add_interactable(&"industrial.switch.on", 0.0)
	_noise.team = Groups.PLAYER
	add_child(_noise)
	_pilot.radius_m = 1.4
	_pilot.brightness = 0.5
	_pilot.casts_shadow = false
	add_child(_pilot)
	_sign = AccessPowerSign.new()
	add_child(_sign)


func map_setup(from: MapMarker) -> void:
	super(from)
	circuit = StringName(from.text("circuit"))


func _ready() -> void:
	_interactable.hold_seconds = _tuning.number("power.switch_seconds")
	_interactable.interacted.connect(func(_actor: Node) -> void: use())
	show_sprite(&"sprite.world.breaker_box")


func _process(_delta: float) -> void:
	var is_live: bool = plant.is_live(circuit)
	_pilot.color = LIT if is_live else DARK
	_sign.colour = _pilot.color
	_sign.is_on = is_live
	_interactable.prompt_key = &"industrial.switch.off" if is_live else &"industrial.switch.on"


func use() -> void:
	var before: Array[StringName] = plant.circuits().filter(plant.is_live)
	var result: IndustrialPlant.Throw = plant.throw(circuit)
	var place: StringName = marker.location.location_id
	var bus: IndustrialEvents = IndustrialEvents.bus()
	if result == IndustrialPlant.Throw.TRIPPED:
		_noise.emit_noise(&"noise.industrial.trip")
		Services.audio.play_at(&"sfx.dens.trip", global_position, level())
		Events.fx.effect_requested.emit(&"fx.sparks", global_position, level(), {})
		Events.ui.toast_requested.emit(&"industrial.tripped", {"count": plant.capacity})
		for each: StringName in before:
			bus.circuit_changed.emit(place, each, false)
		bus.grid_tripped.emit(place)
		return
	_noise.emit_noise(&"noise.industrial.switch")
	var is_on: bool = result == IndustrialPlant.Throw.ON
	var sound: StringName = &"sfx.industrial.power_on" if is_on else &"sfx.industrial.power_off"
	Services.audio.play_at(sound, global_position, level())
	bus.circuit_changed.emit(place, circuit, is_on)
