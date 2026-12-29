extends RefCounted
## Console commands of the audio feature.


func _init() -> void:
	Debug.register(&"sound", "sound [id]", "Play a sound at the player, or count voices", _sound)
	Debug.register(&"music", "music [layer] [0-1]", "Show or set the music layers", _music)
	Debug.register(
		&"ripple", "ripple <degrees> <metres> [0-1] [level]", "Draw a ripple there", _ripple
	)


func _sound(words: PackedStringArray) -> String:
	var audio: AudioSystem = Services.audio as AudioSystem
	if words.is_empty():
		return "%d voices" % audio.voices().size()
	var id: StringName = StringName(words[0])
	if audio.listener() == null:
		audio.play_ui(id)
		return "Played %s" % id
	return "Played %s" % id if audio.play_on(id, audio.listener()) else "Cannot play %s" % id


## The world goes on choosing layers, so a value set here lasts until its next decision.
func _music(words: PackedStringArray) -> String:
	var music: AudioMusic = (Services.audio as AudioSystem).music
	if words.size() == 2 and StringName(words[0]) in AudioMusic.LAYERS:
		music.set_layer(StringName(words[0]), words[1].to_float())
	var lines: PackedStringArray = ["suite: %s" % music.suite]
	for layer: StringName in AudioMusic.LAYERS:
		lines.append("%s: %.2f, going to %.2f" % [layer, music.level(layer), music.wanted(layer)])
	return "\n".join(lines)


func _ripple(words: PackedStringArray) -> String:
	var player: Node2D = (Services.audio as AudioSystem).listener()
	if player == null or words.size() < 2:
		return "Needs an angle, a distance and a player"
	var away: Vector2 = Vector2.from_angle(deg_to_rad(words[0].to_float()))
	var at: Vector2 = player.global_position + away * Units.m(words[1].to_float())
	var loudness: float = words[2].to_float() if words.size() > 2 else 0.5
	var level: Layers.Level = LevelBody.level_of(player)
	if words.size() > 3:
		level = Layers.level_from_name(StringName(words[3]))
	(Events.domain(&"audio") as AudioEvents).ripple_requested.emit(at, level, loudness)
	return "Ripple at %s" % at
