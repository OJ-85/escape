extends NightEvent
## The generator of the hideout coughs and stops. Somebody has to go and start it again.


func begin() -> bool:
	var player: Node2D = director.player()
	var system: HideoutSystem = HideoutSystem.current(director.get_tree())
	var home: HideoutState = null
	if system != null:
		var margin: float = Content.tuning(&"hideout").number("home_margin_m")
		home = system.home_at(player.global_position, LevelBody.level_of(player), margin)
	if home == null or not home.power.is_powered():
		return false
	home.power.switch(false)
	Services.audio.play_ui(&"sfx.hideout.generator_stop")
	var line: StringName = StringName(def.params["line_key"] as String)
	Events.ui.subtitle_requested.emit(&"", line, NpcRadio.reading_seconds(line))
	end()
	return true
