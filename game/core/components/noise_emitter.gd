class_name NoiseEmitter
extends Node2D
## Makes noises that characters can hear. Radii come from content/noise.

const KEY: StringName = &"noise"

@export var team: StringName = &""

## Multiplies every radius. Crouching or perks change it.
var radius_scale: float = 1.0


static func of(node: Node) -> NoiseEmitter:
	return Components.find(node, KEY) as NoiseEmitter


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


## Emits a noise by content ID, such as &"noise.walk".
func emit_noise(noise_id: StringName) -> void:
	var def: NoiseDef = Content.noises.get_def(noise_id) as NoiseDef
	if def == null:
		return
	var noise: NoiseEvent = NoiseEvent.new()
	noise.id = noise_id
	noise.position = global_position
	noise.level = LevelBody.level_of(self)
	noise.radius_m = def.radius_m * radius_scale
	noise.source = Components.entity_of(self)
	noise.team = team
	Events.senses.noise_emitted.emit(noise)
