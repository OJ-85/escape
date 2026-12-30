class_name PlatformService
extends Node
## The store the game runs on. This base has no store; the Steam item replaces it.


func store_name() -> StringName:
	return &"none"


func unlock_achievement(_id: StringName) -> void:
	pass


## A translation key with values, shown on the player's store profile.
func set_presence(_text_key: StringName, _params: Dictionary = {}) -> void:
	pass


## True when the game runs on a Steam Deck or similar handheld.
func is_handheld() -> bool:
	return false


## Tells the accounts of a shared computer apart. Empty without a store.
func user_id() -> String:
	return ""


## The gamepad the player holds. A store may stand between it and the game and hide its name.
func gamepad_name(joy: int) -> String:
	return Input.get_joy_name(joy)


## Opens the store's keyboard on the screen, beside the field that is typed into, in window
## pixels. False when there is none, and the player has to have a real one.
func open_keyboard(_field: Rect2) -> bool:
	return false
