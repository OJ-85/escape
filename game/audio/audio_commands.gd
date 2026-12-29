extends RefCounted
## Console commands of the audio feature.


func _init() -> void:
	Debug.register(&"sound", "sound [id]", "Play a sound at the player, or count voices", _sound)
	Debug.register(&"music", "music [layer] [0-1]", "Show or set the music layers", _music)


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
