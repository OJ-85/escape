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
