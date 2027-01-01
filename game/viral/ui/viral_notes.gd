class_name ViralNotes
extends VBoxContainer
## The page about Pallor in the journal: how much of it is in the player, what each stage
## brings, and what helps. The numbers come from the tuning, so they are always the real ones.

const GAP: int = 14


func _ready() -> void:
	add_theme_constant_override(&"separation", GAP)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var meter: MeterComponent = MeterComponent.of(player, &"viral_load") if player != null else null
	var viral: ViralLoad = ViralLoad.of(player) if player != null else null
	var now: int = roundi(meter.value) if meter != null else 0
	add_child(
		UiKit.plain_label(Localization.text(&"viral.notes.now", {"percent": now}), UiKit.STRONG)
	)
	_add_text(&"viral.notes.about")
	for state: StringName in ViralLoad.STATES:
		if state == ViralLoad.CLEAN:
			continue
		var from: int = ViralLoad.tuning().integer("states.%s.from" % state)
		var is_here: bool = viral != null and viral.is_at_least(state)
		var line: String = Localization.text(StringName("viral.notes." + state), {"percent": from})
		_add(line, UiKit.STRONG if is_here else &"")
		if viral != null and viral.mutations.has(state):
			_chosen(ViralMutationDef.find(viral.mutations[state]), is_here)
	add_child(UiKit.label("viral.notes.cure_title", UiKit.SECTION))
	_add_text(
		&"viral.notes.cure",
		{"points": ViralLoad.tuning().integer("uv_sleep.points")},
	)


func _add_text(key: StringName, words: Dictionary = {}) -> void:
	_add(Localization.text(key, words), &"")


func _add(text: String, kind: StringName) -> void:
	var label: Label = UiKit.plain_label(text, kind)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)


func _chosen(mutation: ViralMutationDef, active: bool) -> void:
	var row := UiKit.row(GAP)
	var hand := ViralChoiceScreen.stamp(mutation.id, 64)
	hand.modulate.a = 1.0 if active else .55
	row.add_child(hand)
	var words := UiKit.column(3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(UiKit.label(mutation.name_key, UiKit.STRONG))
	var description := UiKit.label(mutation.desc_key, UiKit.CAPTION)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(description)
	row.add_child(words)
	add_child(row)
