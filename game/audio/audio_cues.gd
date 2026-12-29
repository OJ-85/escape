class_name AudioCues
extends Node
## Plays sounds for things other features announce, so that they need no audio code:
## noises that a sound names in `on_noise`, signals it names in `on_event`, and the core events
## below.

## Footsteps on ground that has sounds of its own are `sfx.step.<surface>` instead of these.
const STEPS: Array[StringName] = [&"sfx.player.step", &"sfx.player.run"]

var _by_noise: Dictionary[StringName, StringName] = {}


func _ready() -> void:
	for def: ContentDef in Content.registry(&"sounds").all():
		var noise: StringName = (def as AudioSoundDef).on_noise
		if noise != &"":
			_by_noise[noise] = def.id
		if (def as AudioSoundDef).on_event != "":
			_listen(def as AudioSoundDef)
	Events.senses.noise_emitted.connect(_on_noise)
	Events.items.picked_up.connect(_on_item.bind(&"sfx.items.pickup"))
	Events.items.dropped.connect(_on_item.bind(&"sfx.items.drop"))
	Events.items.used.connect(_on_used)
	Events.items.equipped.connect(_on_equipped)
	Events.items.container_opened.connect(
		func(_entity: Node, container: Node) -> void: _play(&"sfx.items.container", container)
	)
	Events.world.door_changed.connect(_on_door)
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
		var sound: StringName = _on_ground(_by_noise[noise.id], noise)
		var voice: int = Services.audio.play_at(sound, noise.position, noise.level)
		# A quieter step, from crouching or a perk, also sounds quieter.
		var usual: float = (Content.noises.get_def(noise.id) as NoiseDef).radius_m
		if usual > 0.0:
			Services.audio.set_volume(voice, noise.radius_m / usual)


func _on_ground(sound: StringName, noise: NoiseEvent) -> StringName:
	if not STEPS.has(sound):
		return sound
	var surface: StringName = AudioSurface.at(get_tree(), noise.position, noise.level)
	if surface == &"":
		return sound
	var ending: String = "_run" if sound == &"sfx.player.run" else ""
	return StringName("sfx.step.%s%s" % [surface, ending])


## `on_event` is `<domain>.<signal>`, for the domains of Events and those features have added.
func _listen(def: AudioSoundDef) -> void:
	var domain: String = def.on_event.get_slice(".", 0)
	var bus: Object = Events.get(domain) as Object
	if bus == null:
		bus = Events.domain(StringName(domain))
	var event: String = def.on_event.get_slice(".", 1)
	if bus == null or not bus.has_signal(event):
		push_error("%s waits for %s, which does not exist" % [def.id, def.on_event])
		return
	bus.connect(event, func(...values: Array) -> void: _on_event(def, values))


func _on_event(def: AudioSoundDef, values: Array) -> void:
	for index: String in def.when:
		var allowed: Variant = def.when[index]
		var value: String = str(values[index.to_int()])
		if not (allowed as Array).has(value) if allowed is Array else str(allowed) != value:
			return
	if def.bus != &"world":
		Services.audio.play_ui(def.id)
		return
	for value: Variant in values:
		if value is Node2D:
			_play(def.id, value as Node2D)
			return
	_play(def.id, get_tree().get_first_node_in_group(Groups.PLAYER))


func _on_item(entity: Node, _stack: ItemStack, sound: StringName) -> void:
	_play(sound, entity)


## `cues.used` in the tuning file names the sounds of single items. Food is eaten.
func _on_used(entity: Node, stack: ItemStack) -> void:
	var own: Dictionary = Content.tuning(&"audio").table("cues.used")
	var sound: String = own.get(String(stack.item_id), "sfx.items.use")
	if not own.has(String(stack.item_id)) and Content.items.get_def(stack.item_id).has_tag(&"food"):
		sound = "sfx.items.eat"
	_play(StringName(sound), entity)


func _on_equipped(entity: Node, _slot: StringName, stack: ItemStack) -> void:
	if stack != null:
		_play(&"sfx.items.equip", entity)


## A door that is broken down has a sound of its own, from its noise.
func _on_door(door: Node, is_open: bool) -> void:
	if door.get(&"is_broken") != true:
		_play(&"sfx.world.door" if is_open else &"sfx.world.door_close", door)


## Infected cry out by themselves. The player only when it hurts, not from every tick of a burn.
func _on_damaged(entity: Node, info: DamageInfo) -> void:
	var minimum: float = Content.tuning(&"audio").number("cues.hurt_minimum")
	if entity.is_in_group(Groups.PLAYER) and info.amount >= minimum:
		_play(&"sfx.player.hurt", entity)


func _play(sound: StringName, source: Node) -> void:
	if source is Node2D and source.is_inside_tree():
		var at: Vector2 = (source as Node2D).global_position
		Services.audio.play_at(sound, at, LevelBody.level_of(source))
