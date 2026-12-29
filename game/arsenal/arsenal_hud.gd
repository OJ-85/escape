class_name ArsenalHud
extends VBoxContainer
## What works for a while and how long, and the battery of the lamp. It stands on top of what
## is wrong with the player, at the lower left.

const LEFT: float = 40.0
const GAP: float = 6.0
## Without the list of conditions: clears the status tag, like that list does.
const BOTTOM: float = ViralConditions.BOTTOM

var _lines: Array[Label] = []
var _conditions: Control = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = LEFT
	add_theme_constant_override(&"separation", int(GAP))


func _process(_delta: float) -> void:
	_show(lines())
	if not is_instance_valid(_conditions):
		var found: Array[Node] = get_parent().find_children("*", "ViralConditions", true, false)
		_conditions = found[0] as Control if not found.is_empty() else null
	var below: float = 0.0
	if _conditions != null and _conditions.get_child_count() > 0:
		below = _conditions.size.y + GAP
	offset_top = -BOTTOM - below
	offset_bottom = -BOTTOM - below


func lines() -> PackedStringArray:
	var result: PackedStringArray = []
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	var effects: ArsenalEffects = ArsenalEffects.of(player) if player != null else null
	if effects == null:
		return result
	var charge: float = effects.charge()
	if charge >= 0.0 and charge < 1.0:
		var lamp: ItemStack = InventoryComponent.of(player).worn(ArsenalEffects.LIGHT_SLOT)
		var lamp_name: String = Localization.text(ItemDef.of(lamp).name_key)
		var words: Dictionary = {"item": lamp_name, "percent": ceili(charge * 100.0)}
		result.append(Localization.text(&"arsenal.hud.lamp", words))
	for buff: StringName in effects.active():
		var seconds: int = ceili(effects.seconds_left(buff))
		var words: Dictionary = {"item": ArsenalEffects.name_of(buff), "seconds": seconds}
		result.append(Localization.text(&"arsenal.hud.buff", words))
	return result


func _show(texts: PackedStringArray) -> void:
	while _lines.size() < texts.size():
		var panel: PanelContainer = PanelContainer.new()
		panel.theme_type_variation = &"HudPanel"
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var line: Label = UiKit.plain_label("", UiKit.CAPTION)
		panel.add_child(line)
		add_child(panel)
		_lines.append(line)
	for index: int in _lines.size():
		(_lines[index].get_parent() as Control).visible = index < texts.size()
		if index < texts.size():
			_lines[index].text = texts[index]
