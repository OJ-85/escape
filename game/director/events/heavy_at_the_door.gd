extends NightEvent
## Something that breaks doors comes for the hideout. Until the big ones of a region exist, a
## fast group takes their place.


func begin() -> bool:
	var choices: Dictionary = def.params["enemies"]
	for id: String in choices:
		if not Content.enemies.has(StringName(id)):
			continue
		var group: Array[StringName] = []
		for _unit: int in roundi(choices[id] as float):
			group.append(StringName(id))
		if not director.send(group):
			return false
		var sound: StringName = StringName(def.params["sound"] as String)
		var home: Node2D = NightSiege.home_around(director.player())
		Services.audio.play_at(sound, home.global_position, LevelBody.level_of(home))
		end()
		return true
	return false
