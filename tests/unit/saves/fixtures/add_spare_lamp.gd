extends RefCounted
## A migration for tests: a later version of the game has one more lamp.


func migrate(data: Dictionary) -> void:
	data["records"]["fixture.spare"] = {"state": {"lit": true}}
