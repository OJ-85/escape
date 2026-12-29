class_name MineHorn
extends DenThing
## A `mine_horn circuit=<name>` marker: the shift horn of the mine. It sounds only while its circuit
## is live, and it draws so much that the breaker trips. Whatever sings near it falls silent.
## While it is live it hums, and what hears that comes to look: the player only has to wait.

const GROUP: StringName = &"mine_horns"
const HUM: StringName = &"sfx.world.generator"

var circuit: StringName = &""

var _shown: StringName = &""
var _until_hum: float = 0.0
var _voice: int = AudioService.NO_VOICE

@onready var _interactable: Interactable = $Interactable
@onready var _noise: NoiseEmitter = $NoiseEmitter


func map_setup(marker: MapMarker) -> void:
	circuit = StringName(marker.text("circuit"))


func _ready() -> void:
	add_to_group(GROUP)
	_interactable.hold_seconds = _tuning().number("horn.hold_seconds")
	_interactable.condition = func(_actor: Node) -> bool: return is_ready()
	_interactable.interacted.connect(func(_actor: Node) -> void: sound())
	tree_exiting.connect(_go_quiet)
	_process(0.0)


func _process(delta: float) -> void:
	_hum(delta)
	var look: StringName = &"sprite.coldwater.horn_on" if is_ready() else &"sprite.coldwater.horn"
	if look != _shown:
		_shown = look
		show_sprite(look)


func _hum(delta: float) -> void:
	if not is_ready():
		_until_hum = 0.0
		_go_quiet()
		return
	if _voice == AudioService.NO_VOICE:
		_voice = Services.audio.play_on(HUM, self)
	_until_hum -= delta
	if _until_hum <= 0.0:
		_until_hum += _tuning().number("horn.hum_seconds")
		_noise.emit_noise(&"noise.coldwater.horn_hum")


func _go_quiet() -> void:
	if _voice != AudioService.NO_VOICE:
		Services.audio.stop(_voice, 0.2)
		_voice = AudioService.NO_VOICE


func is_ready() -> bool:
	# The den closes a frame before its things are gone.
	if not den().is_open():
		return false
	return den().power.is_live(circuit) and not den().state_of(den().def.id).is_cleared


## Breaks the song of every Deep Choir within reach. Returns whether there was one.
func sound() -> bool:
	if not is_ready():
		return false
	var level: Layers.Level = LevelBody.level_of(self)
	Services.audio.play_at(&"sfx.coldwater.mine_horn", global_position, level)
	_noise.emit_noise(&"noise.coldwater.mine_horn")
	var has_broken: bool = false
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.behaviour is not DeepChoirBehaviour:
			continue
		var distance: float = infected.global_position.distance_to(global_position)
		if distance <= Units.m(_tuning().number("horn.reach_m")):
			has_broken = (infected.behaviour as DeepChoirBehaviour).break_song() or has_broken
	den().power.trip(circuit)
	Events.fx.effect_requested.emit(&"fx.sparks", global_position, level, {})
	return has_broken


## The horn on a circuit, or null.
static func of_circuit(tree: SceneTree, wanted: StringName) -> MineHorn:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as MineHorn).circuit == wanted:
			return node as MineHorn
	return null


func _tuning() -> TuningTable:
	return Content.tuning(&"deep_choir")
