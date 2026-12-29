class_name ViralConditions
extends VBoxContainer
## What is wrong with the player and what helps, above the status tag: bleeding, a fracture,
## den air, and the last seconds of a full Viral Load. Empty while nothing is wrong.

const LEFT: float = 40.0
## Clears the status tag, which is 116 high and 40 from the edge.
const BOTTOM: float = 172.0
const DANGER: StringName = &"danger"
const STEEL: StringName = &"steel"
const INFECTION: StringName = &"infection"

## What is shown: each {"key", "colour", "words"}.
var shown: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(UiHudShell.CORNER)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = LEFT
	offset_top = -BOTTOM
	offset_bottom = -BOTTOM
	add_theme_constant_override(&"separation", 6)


func _process(_delta: float) -> void:
	var now: Array[Dictionary] = _conditions()
	if now != shown:
		shown = now
		_rebuild()


func _conditions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	if player == null or HealthComponent.of(player).is_dead():
		return result
	var viral: ViralLoad = ViralLoad.of(player)
	if viral != null:
		_add_viral(result, viral)
	var wounds: CombatWounds = CombatWounds.of(player)
	if wounds != null and wounds.has(CombatWounds.BLEEDING):
		result.append(_entry("bleeding", DANGER))
	if wounds != null and wounds.has(CombatWounds.FRACTURE):
		result.append(_entry("fracture", STEEL))
	return result


func _add_viral(result: Array[Dictionary], viral: ViralLoad) -> void:
	if viral.state == ViralLoad.LOST:
		var seconds: int = ceili(viral.body.lost_left)
		result.append(_entry("lost", INFECTION, {"seconds": seconds}))
	var breath: ViralBreath = viral.breath
	if breath.strength <= 0.0:
		return
	if breath.is_protected():
		var left: float = ViralBreath.filter_left(breath.respirator())
		result.append(_entry("filter", STEEL, {"percent": ceili(left * 100.0)}))
	else:
		result.append(_entry("air", INFECTION))


func _entry(condition: String, colour: StringName, words: Dictionary = {}) -> Dictionary:
	return {"key": "viral.condition." + condition, "colour": colour, "words": words}


func _rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	for entry: Dictionary in shown:
		var key: String = entry["key"]
		var panel: PanelContainer = PanelContainer.new()
		panel.theme_type_variation = &"HudPanel"
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var row: HBoxContainer = UiKit.row(14)
		var text: String = Localization.text(StringName(key), entry["words"] as Dictionary)
		var title: Label = UiKit.plain_label(text, UiKit.STRONG)
		var colour: Color = get_theme_color(entry["colour"] as StringName, &"Palette")
		title.add_theme_color_override(&"font_color", colour)
		row.add_child(title)
		row.add_child(UiKit.label(key + ".cure", UiKit.CAPTION))
		panel.add_child(row)
		add_child(panel)
