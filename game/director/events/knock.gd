extends NightEvent
## Somebody knocks and asks to be let in. A survivor says something new each time and pays for
## the help. The other voice only repeats itself, and opening to it lets the night in.

const TEXT: String = "director.knock."
const LINES: int = 3

var is_survivor: bool = false
var door: MapDoor = null

var _until_knock: float = 0.0
var _knocks: int = 0


func begin() -> bool:
	for entrance: Node2D in NightSiege.entrances_of(NightSiege.home_around(director.player())):
		var candidate: MapDoor = entrance as MapDoor
		if candidate != null and not candidate.is_open and not candidate.is_broken:
			door = candidate
	if door == null:
		return false
	is_survivor = director.random().randf() < def.param("survivor_share")
	Events.world.door_changed.connect(_on_door_changed)
	return true


func tick(delta: float) -> void:
	if not is_instance_valid(door) or door.is_broken:
		end()
		return
	_until_knock -= delta
	if _until_knock > 0.0:
		return
	_until_knock = def.param("every_seconds")
	if _knocks >= roundi(def.param("knocks")):
		if is_survivor:
			_say("leaves")
		end()
		return
	Services.audio.play_at(
		StringName(def.params["sound"] as String), door.global_position, LevelBody.level_of(door)
	)
	_say("survivor_%d" % (_knocks % LINES + 1) if is_survivor else "other")
	_knocks += 1


func finish() -> void:
	if Events.world.door_changed.is_connected(_on_door_changed):
		Events.world.door_changed.disconnect(_on_door_changed)


func _on_door_changed(changed: Node, is_open: bool) -> void:
	if changed != door or not is_open or door.is_broken or is_over:
		return
	if is_survivor:
		_say("thanks")
		var gifts: Array = def.params["gifts"]
		var gift: String = gifts[director.random().randi() % gifts.size()]
		var stack: ItemStack = ItemStack.create(StringName(gift))
		var level: Layers.Level = LevelBody.level_of(door)
		ItemPickup.spawn(WorldRoot.current(director.get_tree()), stack, door.global_position, level)
	else:
		_say("nobody")
		var group: Array[StringName] = []
		for id: String in def.params["enemies"]:
			group.append(StringName(id))
		director.send(group)
	end()


func _say(line: String) -> void:
	Events.ui.subtitle_requested.emit(
		&"director.knock.speaker", StringName(TEXT + line), def.param("line_seconds")
	)
