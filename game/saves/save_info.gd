class_name SaveInfo
extends RefCounted
## What a menu shows about one save, read without loading the save itself.

const MANUAL: StringName = &"manual"
const AUTOSAVE: StringName = &"autosave"
const KEEPSAKE: StringName = &"keepsake"

## Pass this to `load_game`.
var id: StringName = &""
var kind: StringName = MANUAL
var day: int = 1
var hour: float = 0.0
var run_seed: int = 0
var playtime_seconds: float = 0.0
## Unix time.
var saved_at: float = 0.0
## Neither the save nor its backup can be read.
var damaged: bool = false


static func from_dict(save_id: StringName, data: Dictionary) -> SaveInfo:
	var info: SaveInfo = SaveInfo.new()
	info.id = save_id
	info.kind = SaveFiles.kind_of(save_id)
	info.day = int(data.get("day", 1) as float)
	info.hour = data.get("hour", 0.0) as float
	info.run_seed = (data.get("seed", "0") as String).to_int()
	info.playtime_seconds = data.get("playtime_seconds", 0.0) as float
	info.saved_at = data.get("saved_at", 0.0) as float
	return info
