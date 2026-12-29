extends NightEvent
## A voice on the radio that is not meant for the player. Each is heard once in a run.


func begin() -> bool:
	var quests: QuestLog = QuestLog.current(director.get_tree())
	var radio: NpcRadio = NpcRadio.current(director.get_tree())
	if quests == null or radio == null or radio.is_busy():
		return false
	for id: String in def.params["messages"]:
		var flag: StringName = StringName("night_visits.heard." + id.get_slice(".", 2))
		if not quests.has_flag(flag):
			quests.set_flag(flag)
			radio.send(StringName(id))
			end()
			return true
	# All of them were heard. Silence is an answer too.
	Services.audio.play_ui(NpcRadio.STATIC)
	end()
	return true
