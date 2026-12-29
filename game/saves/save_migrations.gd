class_name SaveMigrations
extends RefCounted
## Brings the content of older saves up to date.
##
## A migration is a script in the `save_migrations` slot with
## `migrate(data: Dictionary) -> void`. Each save lists the IDs of the migrations it already
## has, so features can add theirs in any order without sharing a version number.

const SLOT: StringName = &"save_migrations"
## The layout of the save itself. Version 1 had no list of migrations.
const VERSION: int = 2

var _entries: Array[ExtensionEntry] = []


func _init(entries: Array[ExtensionEntry]) -> void:
	_entries = entries


func ids() -> Array[String]:
	var result: Array[String] = []
	for entry: ExtensionEntry in _entries:
		result.append(String(entry.id))
	return result


## Made by a later version of the game, so this one cannot understand it.
func is_newer(data: Dictionary) -> bool:
	if int(data["version"] as float) > VERSION:
		return true
	var known: Array[String] = ids()
	return data.get("migrations", []).any(func(id: String) -> bool: return id not in known)


func apply(data: Dictionary) -> void:
	var done: Array = data.get("migrations", [])
	for entry: ExtensionEntry in _entries:
		if String(entry.id) not in done:
			entry.create().call(&"migrate", data)
	data["migrations"] = ids()
	data["version"] = VERSION
