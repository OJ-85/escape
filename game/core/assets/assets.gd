extends Node
## Autoload `Assets`: finds art and sound by ID through assets/manifest/*.json.
## An ID without a file gives a visible placeholder, so features never wait for art.
## See docs/contracts/assets.md.

const ROOT: String = "res://assets/manifest"
const PLACEHOLDER_PIXELS: int = 128

## Every ID that was asked for but is not in the manifest.
var missing: Dictionary[StringName, bool] = {}

var _entries: Dictionary[StringName, Dictionary] = {}
var _placeholders: Dictionary[StringName, Texture2D] = {}


func _init() -> void:
	for file: String in DirAccess.get_files_at(ROOT):
		if file.get_extension() != "json":
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROOT.path_join(file)))
		if not parsed is Array:
			push_error("%s is not a JSON array" % file)
			continue
		for item: Dictionary in parsed as Array:
			_entries[StringName(item["id"] as String)] = item


func has(id: StringName) -> bool:
	return _entries.has(id)


## Every ID that starts with a prefix, such as "sprite.stacks.", to load a group before it is seen.
func ids(prefix: String) -> Array[StringName]:
	return _entries.keys().filter(
		func(id: StringName) -> bool: return String(id).begins_with(prefix)
	)


func texture(id: StringName) -> Texture2D:
	var found: Texture2D = _load(id) as Texture2D
	return found if found != null else _placeholder(id)


## A sprite at world scale with the pivot from the manifest.
func sprite(id: StringName) -> Sprite2D:
	var node: Sprite2D = Sprite2D.new()
	node.texture = texture(id)
	node.scale = Vector2.ONE * Units.ART_SCALE
	node.centered = false
	node.offset = -pivot(id)
	return node


## The pivot in pixels from the top left. Defaults to the centre.
func pivot(id: StringName) -> Vector2:
	if has(id) and _entries[id].has("pivot"):
		var pair: Array = _entries[id]["pivot"]
		return Vector2(pair[0] as float, pair[1] as float)
	return texture(id).get_size() / 2.0


## The sound, or null when it does not exist yet.
func sound(id: StringName) -> AudioStream:
	return _load(id) as AudioStream


func font(id: StringName) -> Font:
	return _load(id) as Font


func _load(id: StringName) -> Resource:
	if not has(id):
		missing[id] = true
		return null
	return load("res://" + (_entries[id]["path"] as String))


## A checker in a colour that comes from the ID, so different things look different.
func _placeholder(id: StringName) -> Texture2D:
	if not _placeholders.has(id):
		var hue: float = (String(id).hash() % 360) / 360.0
		var image: Image = Image.create_empty(
			PLACEHOLDER_PIXELS, PLACEHOLDER_PIXELS, false, Image.FORMAT_RGBA8
		)
		image.fill(Color.from_hsv(hue, 0.6, 0.8))
		var half: int = roundi(PLACEHOLDER_PIXELS / 2.0)
		var dark: Color = Color.from_hsv(hue, 0.6, 0.5)
		image.fill_rect(Rect2i(0, 0, half, half), dark)
		image.fill_rect(Rect2i(half, half, half, half), dark)
		_placeholders[id] = ImageTexture.create_from_image(image)
	return _placeholders[id]
