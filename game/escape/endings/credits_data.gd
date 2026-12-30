class_name CreditsData
extends RefCounted
## Who made the game and what it is made of, from content/endings/_credits/credits.json.
## The licence texts of the engine come from the engine itself.

const FOLDER: String = "res://content/endings/_credits"
const FILE: String = FOLDER + "/credits.json"
const ENGINE: String = "Godot Engine"


static func read() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE)) as Dictionary
	data["sections"] = filled(data["sections"] as Array)
	return data


## Without the names that nobody has filled in yet, which stand in brackets, and without the
## sections that have no others.
static func filled(sections: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for section: Dictionary in sections:
		var known: Dictionary = section.duplicate()
		known["names"] = (section["names"] as Array).filter(
			func(who: String) -> bool: return not who.begins_with("[")
		)
		if not (known["names"] as Array).is_empty():
			result.append(known)
	return result


## Everything with a licence that has to come with the game: `name` and `text`.
static func licences() -> Array[Dictionary]:
	var result: Array[Dictionary] = [{"name": ENGINE, "text": Engine.get_license_text()}]
	for font: Dictionary in read()["licences"]:
		var path: String = FOLDER.path_join(font["file"] as String)
		result.append({"name": font["name"], "text": FileAccess.get_file_as_string(path)})
	var texts: Dictionary = Engine.get_license_info()
	for part: Dictionary in Engine.get_copyright_info():
		# The first is the engine again.
		if part["name"] != ENGINE:
			result.append({"name": part["name"], "text": _text_of(part, texts)})
	return result


static func _text_of(part: Dictionary, texts: Dictionary) -> String:
	var blocks: PackedStringArray = []
	var names: PackedStringArray = []
	for piece: Dictionary in part["parts"]:
		for owner: String in piece["copyright"]:
			blocks.append("Copyright (c) " + owner)
		# Such as "MIT and BSD-3-clause".
		for word: String in (piece["license"] as String).replace(" and ", " or ").split(" or "):
			if not word in names:
				names.append(word)
	for id: String in names:
		blocks.append("\n%s\n\n%s" % [id, texts.get(id, "")])
	return "\n".join(blocks)
