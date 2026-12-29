extends Label
## Overlay `player`: gait, speed, stamina, height level and position.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)


func _process(_delta: float) -> void:
	var player: PlayerController = (
		get_tree().get_first_node_in_group(Groups.PLAYER) as PlayerController
	)
	if player == null:
		text = "no player"
		return
	var meter: MeterComponent = MeterComponent.of(player, MeterComponent.STAMINA)
	var at: Vector2 = player.global_position / Units.PER_METRE
	var lines: PackedStringArray = [
		"gait: %s" % PlayerMotor.GAIT_NAMES[player.motor.gait],
		"speed: %.1f m/s" % Units.to_metres(player.get_real_velocity().length()),
		"stamina: %.0f%s" % [meter.value, " (exhausted)" if player.stamina.exhausted else ""],
		"level: %s" % Layers.LEVEL_NAMES[LevelBody.level_of(player)],
		"at: %.1f, %.1f m" % [at.x, at.y],
	]
	text = "\n".join(lines)
