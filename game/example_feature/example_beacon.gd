class_name ExampleBeacon
extends StaticBody2D
## A lamp that the player can switch. Shows how the shared contracts fit together; the walk
## through is in docs/features/example_feature.md.

const LIT_GROUP: StringName = &"example_lit_beacons"

@export var def_id: StringName = &"example.beacon.warm"

var lit: bool = false

var _def: ExampleBeaconDef = null
var _tuning: TuningTable = Content.tuning(&"example_feature")

@onready var _light: PointLight2D = $Light
@onready var _interactable: Interactable = $Interactable
@onready var _noise: NoiseEmitter = $NoiseEmitter


func _ready() -> void:
	_def = Content.registry(&"examples").get_def(def_id) as ExampleBeaconDef
	add_child(Assets.sprite(_def.sprite))
	_light.color = _def.light_colour
	_light.energy = _tuning.number("light_energy")
	_light.texture_scale = Units.m(_def.light_radius_m) * 2.0 / _light.texture.get_width()
	_interactable.interacted.connect(_on_interacted)
	LevelBody.follow(self, _apply_level)
	_show_state()


## Refuses, and tells the player why, when too many beacons are lit already.
func switch() -> bool:
	var limit: int = _tuning.integer("max_lit")
	if not lit and get_tree().get_node_count_in_group(LIT_GROUP) >= limit:
		Events.ui.toast_requested.emit(&"example_feature.too_many", {"count": limit})
		return false
	lit = not lit
	_show_state()
	_noise.emit_noise(_def.noise)
	(Events.domain(&"example") as ExampleEvents).beacon_switched.emit(self, lit)
	return true


func save_state() -> Dictionary:
	return {"lit": lit}


func load_state(state: Dictionary) -> void:
	lit = state["lit"] as bool
	_show_state()


func _on_interacted(_actor: Node) -> void:
	switch()


func _show_state() -> void:
	_light.enabled = lit
	if lit:
		add_to_group(LIT_GROUP)
	elif is_in_group(LIT_GROUP):
		remove_from_group(LIT_GROUP)


func _apply_level(level: Layers.Level) -> void:
	_light.range_item_cull_mask = Layers.light_bit(level)
	_light.shadow_item_cull_mask = Layers.light_bit(level)
