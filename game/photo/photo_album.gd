class_name PhotoAlbum
extends RefCounted
## Keeps pictures: in the player's own folder for pictures, or in the browser's hands.

const FOLDER: String = "Escape"
const FALLBACK: String = "user://photos"

## Where pictures go instead, for tests.
static var folder: String = ""


## Returns what to tell the player.
static func keep(picture: Image) -> String:
	var name: String = _name()
	if OS.has_feature("web"):
		var data: String = Marshalls.raw_to_base64(picture.save_png_to_buffer())
		JavaScriptBridge.get_interface("window").call(&"escapePicture", name, data)
		return Localization.text(&"photo.handed_over")
	for place: String in _places():
		DirAccess.make_dir_recursive_absolute(place)
		var path: String = _free_path(place, name)
		if picture.save_png(path) == OK:
			return Localization.text(&"photo.saved", {"path": ProjectSettings.globalize_path(path)})
	return Localization.text(&"photo.failed")


static func _places() -> Array[String]:
	if folder != "":
		return [folder]
	var pictures: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pictures == "":
		return [FALLBACK]
	return [pictures.path_join(FOLDER), FALLBACK]


## The day and the time in the game, such as "escape_day_3_2130.png".
static func _name() -> String:
	var minutes: int = floori(GameClock.hour() * 60.0)
	return "escape_day_%d_%02d%02d.png" % [GameClock.day(), floori(minutes / 60.0), minutes % 60]


static func _free_path(place: String, name: String) -> String:
	var path: String = place.path_join(name)
	var number: int = 2
	while FileAccess.file_exists(path):
		path = place.path_join("%s_%d.png" % [name.get_basename(), number])
		number += 1
	return path
