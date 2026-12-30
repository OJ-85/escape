# The names are those of the library.
# gdlint: disable=function-name
class_name FakeSteam
extends Object
## Stands in for the GodotSteam library: the same names, and a Steam that remembers.

@warning_ignore("unused_signal")
signal overlay_toggled(active: bool, by_user: bool, app_id: int)

var status: int = 0
var is_deck: bool = false
var user: int = 76561190000000001
## Achievements that were set up at Steam, and whether the player has them.
var achievements: Dictionary[String, bool] = {}
var presence: Dictionary[String, String] = {}
var kinds: Dictionary[int, int] = {}
var field: Rect2i = Rect2i()
var app: int = 0
var ticks: int = 0
var stored: int = 0
## How often Steam refuses to store before it does.
var refusals: int = 0
var is_running: bool = false


func knows_all() -> void:
	for def: AchievementDef in AchievementDef.all():
		achievements[AchievementDef.api_name(def.id)] = false


func unlocked() -> Array:
	return achievements.keys().filter(func(id: String) -> bool: return achievements[id])


func steamInitEx(app_id: int, _embed_callbacks: bool) -> Dictionary:
	app = app_id
	is_running = status == 0
	return {"status": status, "verbal": "Steam is not running" if status != 0 else "Fine"}


func run_callbacks() -> void:
	ticks += 1


func steamShutdown() -> void:
	is_running = false


func getSteamID() -> int:
	return user


func isSteamRunningOnSteamDeck() -> bool:
	return is_deck


func getAchievement(id: String) -> Dictionary:
	return {"ret": achievements.has(id), "achieved": achievements.get(id, false)}


func setAchievement(id: String) -> bool:
	achievements[id] = true
	return true


func storeStats() -> bool:
	if refusals > 0:
		refusals -= 1
		return false
	stored += 1
	return true


func setRichPresence(key: String, value: String) -> bool:
	presence[key] = value
	return true


func clearRichPresence() -> void:
	presence.clear()


func inputInit(_explicit_frames: bool) -> bool:
	return true


func getControllerForGamepadIndex(slot: int) -> int:
	return slot + 100 if kinds.has(slot) else 0


func getInputTypeForHandle(handle: int) -> int:
	return kinds[handle - 100]


func showFloatingGamepadTextInput(_kind: int, x: int, y: int, width: int, height: int) -> bool:
	field = Rect2i(x, y, width, height)
	return true
