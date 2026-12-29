class_name SaveFile
extends RefCounted
## One save on disk: a header line and a content line, both JSON.
##
## The header has the checksum of the content, so a damaged file is always noticed, and the
## facts that menus show. A save is written to a new file first and the previous one is kept
## as a backup, so a crash at any moment leaves at least one good file.

const EXTENSION: String = ".save"
const NEW: String = ".new"
const BACKUP: String = ".bak"

var header: Dictionary = {}
var content: String = ""


static func write(path: String, known: Dictionary, text: String) -> bool:
	var first: String = JSON.stringify({"sha256": text.sha256_text(), "facts": known})
	return import_text(path, "%s\n%s\n" % [first, text])


## The facts in the header of an exported text, or empty when it is not a save.
static func facts_in(whole: String) -> Dictionary:
	var parsed: Variant = _parse(whole.get_slice("\n", 0).to_utf8_buffer())
	if not parsed is Dictionary or not (parsed as Dictionary).get("facts") is Dictionary:
		return {}
	return (parsed as Dictionary)["facts"]


static func export_text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if is_intact(path) else ""


## Writes both lines of a save as they are.
static func import_text(path: String, whole: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var file: FileAccess = FileAccess.open(path + NEW, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(whole)
	var error: Error = file.get_error()
	file.close()
	# A full disk is not always reported, so read the file back before trusting it.
	if error != OK or _read_one(path + NEW) == null:
		DirAccess.remove_absolute(path + NEW)
		return false
	# A damaged save must not replace a good backup.
	if _read_one(path) != null and DirAccess.rename_absolute(path, path + BACKUP) != OK:
		return false
	return DirAccess.rename_absolute(path + NEW, path) == OK


## The newest intact version, or null. A complete `.new` file means that the game stopped
## between the two renames, so it is newer than the backup.
static func read(path: String) -> SaveFile:
	for candidate: String in [path, path + NEW, path + BACKUP]:
		var file: SaveFile = _read_one(candidate)
		if file != null:
			return file
	return null


## False when `read` would have to use an older copy.
static func is_intact(path: String) -> bool:
	return _read_one(path) != null


static func exists(path: String) -> bool:
	return [path, path + NEW, path + BACKUP].any(FileAccess.file_exists)


static func delete(path: String) -> void:
	for candidate: String in [path, path + NEW, path + BACKUP]:
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)


static func delete_backup(path: String) -> void:
	if is_intact(path) and FileAccess.file_exists(path + BACKUP):
		DirAccess.remove_absolute(path + BACKUP)


func facts() -> Dictionary:
	return header["facts"]


static func _read_one(path: String) -> SaveFile:
	if not FileAccess.file_exists(path):
		return null
	# Bytes, because decoding damaged text would log an engine error for every bad byte.
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var end: int = bytes.find(10)
	# The header's own line end cannot also be the last one: then the content is missing.
	if end < 0 or end == bytes.size() - 1 or bytes[-1] != 10:
		return null
	var file: SaveFile = SaveFile.new()
	var parsed: Variant = _parse(bytes.slice(0, end))
	if not parsed is Dictionary:
		return null
	file.header = parsed
	var body: PackedByteArray = bytes.slice(end + 1, bytes.size() - 1)
	if file.header.get("sha256") != _sha256(body) or not file.header.get("facts") is Dictionary:
		return null
	file.content = body.get_string_from_utf8()
	return file


static func _sha256(bytes: PackedByteArray) -> String:
	var hashing: HashingContext = HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		hashing.update(bytes)
	return hashing.finish().hex_encode()


## Null instead of an error for anything that is not JSON.
static func _parse(bytes: PackedByteArray) -> Variant:
	for byte: int in bytes:
		if byte < 32 or byte > 126:
			return null
	var json: JSON = JSON.new()
	return json.data if json.parse(bytes.get_string_from_ascii()) == OK else null
