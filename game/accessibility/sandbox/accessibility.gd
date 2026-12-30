extends Sandbox
## Captions for sounds from several sides, and the second signs beside colours: a plain and a
## striped bar, a switch that is on and one that is off.

const SOUNDS: Dictionary[StringName, Vector2] = {
	&"sfx.infected.husk_notice": Vector2(-6, 0),
	&"sfx.infected.shrieker_scream": Vector2(8, -6),
	&"sfx.world.glass": Vector2(0, 7),
}

var _until_sounds: float = 0.5


func _ready() -> void:
	Settings.set_value(AccessCaptions.SETTING, true)
	super._ready()
	var signs: Node2D = Node2D.new()
	signs.position = Vector2(-120, 60)
	add_child(signs)
	for index: int in 2:
		var is_marked: bool = index == 1
		var tint: Color = Color(0.85, 0.3, 0.25) if is_marked else Color(0.4, 0.8, 0.5)
		var bar: ProgressBar = ProgressBar.new()
		bar.max_value = 1.0
		bar.value = 0.7
		bar.show_percentage = false
		bar.position = Vector2(0, index * 24)
		bar.size = Vector2(80, 12)
		bar.modulate = tint
		signs.add_child(bar)
		AccessStripes.mark(bar, is_marked)
		var power: AccessPowerSign = AccessPowerSign.new()
		power.position = Vector2(100, index * 24 + 6)
		power.colour = tint
		power.is_on = not is_marked
		signs.add_child(power)


func _process(delta: float) -> void:
	_until_sounds -= delta
	if _until_sounds <= 0.0:
		_until_sounds = 6.0
		play_all()


func play_all() -> void:
	for sound: StringName in SOUNDS:
		var at: Vector2 = player.global_position + SOUNDS[sound] * Units.PER_METRE
		Services.audio.play_at(sound, at, player_level)


func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super.golden_setup(params)
	play_all()


func _exit_tree() -> void:
	Settings.reset_to_default(AccessCaptions.SETTING)
