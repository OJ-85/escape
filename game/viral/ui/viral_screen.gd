class_name ViralScreen
extends CanvasLayer
## How the world looks through infected eyes: pale veins from the edges, washed-out colour,
## lighter darkness and glaring daylight. It also announces new states.

const GROUP: StringName = &"viral_screen"
const SHADER: Shader = preload("res://game/viral/ui/viral_screen.gdshader")
## How much of it is shown, for players whom it makes sick or who can no longer read the picture.
const SETTING: StringName = &"setting.accessibility.infection_effects"
## Lighter darkness helps to see, so it always stays.
const HELPFUL: StringName = &"lift"
const LOOKS: Array[StringName] = [&"veins", &"pallor", &"lift", &"glare", &"closing"]

var _material: ShaderMaterial = ShaderMaterial.new()
var _cover: ColorRect = ColorRect.new()
var _shown: Dictionary[StringName, float] = {}
var _dress := ViralDress.new()
var _phase: float = 0.0
var _tuning: TuningTable = ViralLoad.tuning()


static func current(tree: SceneTree) -> ViralScreen:
	return tree.get_first_node_in_group(GROUP) as ViralScreen


func _init() -> void:
	# Like PostStack, which is created earlier and so lies below this.
	layer = 0
	add_to_group(GROUP)
	_material.shader = SHADER


func _ready() -> void:
	_cover.material = _material
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	Events.progress.viral_state_changed.connect(_on_state_changed)
	snap()


func _exit_tree() -> void:
	_dress.clear()


func _process(delta: float) -> void:
	# Integrate the pulse. Multiplying elapsed play time by changing heart rate
	# would make the pulse flash rapidly during a late change of state.
	_phase = fposmod(_phase + delta * (.68 + .35 * strength(&"veins")), 1.)
	_blend(delta / _tuning.number("screen.blend_seconds"))


## Shows the look of the present state at once.
func snap() -> void:
	_blend(1.0)


func strength(look: StringName) -> float:
	return _shown.get(look, 0.0)


func _blend(step: float) -> void:
	var player := get_tree().get_first_node_in_group(Groups.PLAYER)
	var viral := ViralLoad.of(player) if player != null else null
	var state: StringName = viral.state if viral != null else ViralLoad.CLEAN
	var rig := player.get_node_or_null(^"Visual") as ArtRig if player != null else null
	_dress.show_on(rig, state)
	var total: float = 0.0
	for look: StringName in LOOKS:
		var goal: float = _tuning.number("screen.%s.%s" % [state, look])
		if look == &"glare" and viral != null:
			var own: float = ViralLoad.tuning().table("states.%s.effects" % state).get("glare", 0.0)
			var left: float = viral.effect(&"glare") / own if own > 0.0 else 1.0
			goal *= viral.body.sun() * clampf(left, 0.0, 1.0)
		_shown[look] = move_toward(_shown.get(look, 0.0), goal, step)
		var seen: float = _shown[look] * (1.0 if look == HELPFUL else Settings.number(SETTING))
		_material.set_shader_parameter(look, seen)
		total += seen
	_material.set_shader_parameter(&"phase", _phase)
	_material.set_shader_parameter(&"pulse", 0.0 if AccessFlash.is_calm() else AccessFlash.amount())
	# The clean player should not pay for a pass over the whole screen.
	_cover.visible = total > 0.0


func _on_state_changed(from: StringName, to: StringName) -> void:
	var rises: bool = ViralLoad.STATES.find(to) > ViralLoad.STATES.find(from)
	var key: String = "viral.toast.%s.%s" % ["up" if rises else "down", to]
	Events.ui.toast_requested.emit(StringName(key), {})
