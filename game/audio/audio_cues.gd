class_name AudioCues
extends Node
## Plays sounds for things other features announce, so that they need no audio code:
## noises that a sound names in `on_noise`, and the core events below.

var _by_noise: Dictionary[StringName, StringName] = {}


func _ready() -> void:
	for def: ContentDef in Content.registry(&"sounds").all():
		var noise: StringName = (def as AudioSoundDef).on_noise
		if noise != &"":
			_by_noise[noise] = def.id
	Events.senses.noise_emitted.connect(_on_noise)
	Events.items.picked_up.connect(_on_item.bind(&"sfx.items.pickup"))
	Events.items.dropped.connect(_on_item.bind(&"sfx.items.drop"))
	Events.items.used.connect(_on_item.bind(&"sfx.items.use"))
	Events.items.equipped.connect(_on_equipped)
	Events.items.container_opened.connect(
		func(_entity: Node, container: Node) -> void: _play(&"sfx.items.container", container)
	)
	Events.combat.entity_damaged.connect(_on_damaged)
	Events.player.died.connect(
		func(_info: DamageInfo) -> void:
			_play(&"sfx.player.death", get_tree().get_first_node_in_group(Groups.PLAYER))
	)
	Events.ui.toast_requested.connect(
		func(_key: StringName, _params: Dictionary) -> void: Services.audio.play_ui(&"sfx.ui.toast")
	)


func _on_noise(noise: NoiseEvent) -> void:
	if _by_noise.has(noise.id):
		var voice: int = Services.audio.play_at(_by_noise[noise.id], noise.position, noise.level)
		# A quieter step, from crouching or a perk, also sounds quieter.
		var usual: float = (Content.noises.get_def(noise.id) as NoiseDef).radius_m
		if usual > 0.0:
			Services.audio.set_volume(voice, noise.radius_m / usual)


func _on_item(entity: Node, _stack: ItemStack, sound: StringName) -> void:
	_play(sound, entity)


func _on_equipped(entity: Node, _slot: StringName, stack: ItemStack) -> void:
	if stack != null:
		_play(&"sfx.items.equip", entity)


## Infected cry out by themselves. The player only when it hurts, not from every tick of a burn.
func _on_damaged(entity: Node, info: DamageInfo) -> void:
	var minimum: float = Content.tuning(&"audio").number("cues.hurt_minimum")
	if entity.is_in_group(Groups.PLAYER) and info.amount >= minimum:
		_play(&"sfx.player.hurt", entity)


func _play(sound: StringName, source: Node) -> void:
	if source is Node2D and source.is_inside_tree():
		var at: Vector2 = (source as Node2D).global_position
		Services.audio.play_at(sound, at, LevelBody.level_of(source))
