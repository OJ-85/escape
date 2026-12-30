extends Control
## Every portrait of the field guide side by side.

const COLUMNS: int = 8
const CELL: float = 270.0


func _ready() -> void:
	var index: int = 0
	for chapter: StringName in [&"infected", &"people"]:
		for entry: GuideEntryDef in GuideEntryDef.of_chapter(chapter):
			var portrait: GuidePortrait = GuidePortrait.create(entry.enemy())
			portrait.position = Vector2(index % COLUMNS, floori(float(index) / COLUMNS)) * CELL
			add_child(portrait)
			index += 1
