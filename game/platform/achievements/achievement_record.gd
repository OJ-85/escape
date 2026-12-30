class_name AchievementRecord
extends RefCounted
## What was earned and counted over all runs, in a file beside the saves. Each store account
## has a file of its own, so that players who share a computer do not earn for each other.

const FOLDER: String = "user://"
const FILE: String = "achievements%s.cfg"
const EARNED: String = "earned"
const COUNTS: String = "counts"
const SEEN: String = "seen"

var path: String = ""
var is_dirty: bool = false

var _file: ConfigFile = ConfigFile.new()


## The record of an account. The first account takes over what was earned without a store.
static func of_user(user: String, folder: String = FOLDER) -> AchievementRecord:
	var record: AchievementRecord = AchievementRecord.new()
	var shared: String = folder.path_join(FILE % "")
	record.path = shared
	if user != "":
		record.path = folder.path_join(FILE % ("_" + user))
		if not FileAccess.file_exists(record.path) and FileAccess.file_exists(shared):
			if DirAccess.rename_absolute(shared, record.path) != OK:
				push_warning("The achievements could not be moved to %s" % record.path)
	record._load()
	return record


func is_earned(id: StringName) -> bool:
	return _file.has_section_key(EARNED, id)


func earn(id: StringName) -> void:
	_file.set_value(EARNED, id, int(Time.get_unix_time_from_system()))
	is_dirty = true


func earned() -> Array[StringName]:
	var result: Array[StringName] = []
	if _file.has_section(EARNED):
		for id: String in _file.get_section_keys(EARNED):
			result.append(StringName(id))
	return result


## How far an achievement has got.
func progress(id: StringName) -> int:
	var value: Variant = _file.get_value(COUNTS, id, 0)
	return maxi(value as int, 0) if value is int else 0


## Counts one more. With `distinct`, the same thing counts only once.
func add(id: StringName, what: StringName, distinct: bool) -> int:
	if distinct:
		var value: Variant = _file.get_value(SEEN, id, PackedStringArray())
		var seen: PackedStringArray = value if value is PackedStringArray else PackedStringArray()
		if String(what) in seen:
			return progress(id)
		seen.append(what)
		_file.set_value(SEEN, id, seen)
	_file.set_value(COUNTS, id, progress(id) + 1)
	is_dirty = true
	return progress(id)


func save() -> void:
	if not is_dirty:
		return
	is_dirty = false
	if _file.save(path) != OK:
		push_warning("The achievements could not be written to %s" % path)


## A missing or damaged file means that nothing was earned yet, never a failed start.
func _load() -> void:
	if FileAccess.file_exists(path) and _file.load(path) != OK:
		_file.clear()
