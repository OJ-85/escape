class_name IndustrialCraneControl
extends IndustrialThing
## A `crane_control line=<name>` marker: the lever that drops the load of a crane on the same map.

var line: StringName = &""

var _interactable: Interactable = null
var _noise: NoiseEmitter = NoiseEmitter.new()


func _init() -> void:
	super()
	_interactable = add_interactable(&"industrial.crane.drop", 0.0)
	_noise.team = Groups.PLAYER
	add_child(_noise)


func map_setup(from: MapMarker) -> void:
	super(from)
	line = StringName(from.text("line"))


func _ready() -> void:
	show_sprite(&"sprite.stacks.crane_control")
	_interactable.condition = func(_actor: Node) -> bool: return is_ready()
	_interactable.interacted.connect(func(_actor: Node) -> void: pull())


func crane() -> IndustrialCrane:
	return IndustrialCrane.of_line(get_tree(), marker.location, line)


func is_ready() -> bool:
	var found: IndustrialCrane = crane()
	return found != null and found.cycle.phase == IndustrialCraneCycle.Phase.TRAVEL


func pull() -> void:
	if is_ready() and crane().release():
		_noise.emit_noise(&"noise.industrial.switch")
		Services.audio.play_at(&"sfx.world.switch", global_position, level())
