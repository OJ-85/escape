extends Node2D
## Contact sheets are drawn in the same 1920 x 1080 canvas as the game.

const COLUMNS: int = 6
const PER_PAGE: int = COLUMNS * 4
const CELL: Vector2 = Vector2(320, 270)
const PROP_SETS: Array[String] = [
	"ART-32",
	"ART-33",
	"ART-34",
	"ART-35",
	"ART-36",
	"ART-37",
	"ART-38",
	"ART-39",
	"ART-40",
	"ART-54",
	"ART-67",
	"ART-70",
	"ART-71",
	"ART-72",
	"ART-73",
	"ART-77",
	"ART-78",
]


func _ready() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color("444642")
	backdrop.size = Vector2(1920, 1080)
	backdrop.z_index = -200
	add_child(backdrop)


func clear() -> void:
	for child: Node in get_children().slice(1):
		child.free()


func bodies() -> void:
	var ids: Array[StringName] = Content.registry(&"rigs").ids()
	var looks: Array[String] = []
	for sprite: StringName in Assets.ids("sprite.people."):
		if String(sprite).ends_with("_torso"):
			looks.append(String(sprite).get_slice(".", 2).trim_suffix("_torso"))
	looks.sort()
	ids.erase(&"rig.human")
	var count: int = ids.size() + looks.size()
	var step: float = 1920.0 / count
	for i: int in count:
		var id: StringName = ids[i] if i < ids.size() else &"rig.human"
		var look: String = "" if i < ids.size() else looks[i - ids.size()]
		var at: Vector2 = Vector2(step * (i + 0.5), 92)
		_rig(id, look, at, 0.9)
		# A second look at the same pose, large enough to judge faces and hands.
		var centre: Vector2 = Vector2(120 + (i % 8) * 240, 296 + floorf(i / 8.0) * 300)
		_rig(id, look, centre, 2.1)
		_label(centre + Vector2(0, 120), look if look else String(id).trim_prefix("rig."))


func _rig(id: StringName, look: String, centre: Vector2, factor: float) -> void:
	var rig: ArtRig = ArtRig.new()
	rig.rig_id = id
	rig.position = centre
	rig.scale = Vector2.ONE * factor
	add_child(rig)
	rig.set_process(false)
	if rig.def.wardrobe != null:
		rig.become(String(id))
	if look:
		rig.wear(StringName(look))
	rig.advance(0.0)


## Use the backlog's sets (street, home, public, etc.) even when IDs share a prefix.
func props() -> Dictionary:
	var groups: Dictionary = {}
	var table: FileAccess = FileAccess.open("res://docs/art/assets.csv", FileAccess.READ)
	table.get_csv_line()
	while not table.eof_reached():
		var row: PackedStringArray = table.get_csv_line()
		var id: String = row[0]
		if not id.begins_with("sprite.") or row[1] not in PROP_SETS:
			continue
		if not Assets.has(StringName(id)):
			if row[2] == "existing":
				push_error("Missing prop " + id)
			continue
		var item: String = row[1].to_lower()
		if not groups.has(item):
			groups[item] = []
		groups[item].append(id)
	return groups


func page(ids: Array) -> void:
	for i: int in ids.size():
		var id: String = ids[i]
		var centre: Vector2 = CELL * Vector2(i % COLUMNS + 0.5, floorf(i / 6.0) + 0.44)
		var prop: Sprite2D = Assets.sprite(StringName(id))
		var fit: Vector2 = Vector2(284, 202) / prop.texture.get_size()
		prop.scale = Vector2.ONE * minf(1.0, minf(fit.x, fit.y))
		prop.position = centre - prop.get_rect().get_center() * prop.scale
		add_child(prop)
		_label(centre + Vector2(0, 115), id.trim_prefix("sprite."))


func _label(centre: Vector2, text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = centre - Vector2(156, 14)
	label.size = Vector2(312, 28)
	add_child(label)
