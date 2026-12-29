class_name DenBreaker
extends DenThing
## A `breaker circuit=<name>` marker: the switch that brings the lamps of its circuit back for
## a while. Loud. The small pilot light burns while it can be thrown.

const GROUP: StringName = &"den_breakers"

var circuit: StringName = &""

var _shown: StringName = &""

@onready var _interactable: Interactable = $Interactable
@onready var _noise: NoiseEmitter = $NoiseEmitter
@onready var _pilot: WorldLight = $Pilot


func map_setup(marker: MapMarker) -> void:
	circuit = StringName(marker.text("circuit"))


func _ready() -> void:
	add_to_group(GROUP)
	_interactable.hold_seconds = Content.tuning(&"dens").number("breaker.hold_seconds")
	_interactable.condition = func(_actor: Node) -> bool: return den().power.is_ready(circuit)
	_interactable.interacted.connect(func(_actor: Node) -> void: throw())
	_process(0.0)


func _process(_delta: float) -> void:
	var power: DenPower = den().power
	_pilot.enabled = power.is_ready(circuit)
	var look: StringName = (
		&"sprite.dens.breaker_on" if power.is_live(circuit) else &"sprite.dens.breaker_off"
	)
	if look != _shown:
		_shown = look
		show_sprite(look)


func throw() -> void:
	if not den().throw_breaker(circuit, global_position):
		return
	_noise.emit_noise(&"noise.dens.breaker")


## Something tears at the box.
func smash() -> void:
	den().power.trip(circuit)
	var level: Layers.Level = LevelBody.level_of(self)
	Services.audio.play_at(&"sfx.dens.trip", global_position, level)
	Events.fx.effect_requested.emit(&"fx.sparks", global_position, level, {})


## The breaker of a circuit, or null.
static func of_circuit(tree: SceneTree, wanted: StringName) -> DenBreaker:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as DenBreaker).circuit == wanted:
			return node as DenBreaker
	return null
