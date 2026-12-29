class_name MementoOptions
extends VBoxContainer
## What to start a new game with, below its difficulty. Only for those who have escaped before.

const NOTHING: StringName = &""


func _ready() -> void:
	var record: EndingRecord = EndingRecord.current()
	var values: Array[StringName] = [NOTHING]
	values.append_array(record.mementos())
	visible = values.size() > 1
	if not visible:
		return
	custom_minimum_size.x = ModeOptions.WIDTH
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_theme_constant_override(&"separation", 8)
	var names: Array[StringName] = []
	for id: StringName in values:
		names.append(&"memento.none" if id == NOTHING else item_name(id))
	var choice: UiChoice = UiChoice.create(values, names, record.next_memento)
	choice.chosen.connect(func(value: Variant) -> void: record.next_memento = value as StringName)
	add_child(UiRow.create(&"memento.title", [choice] as Array[Control]))


static func item_name(ending_id: StringName) -> StringName:
	var item: StringName = EndingRecord.memento_of(ending_id)
	return (Content.items.get_def(item) as ItemDef).name_key
