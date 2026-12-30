class_name AccessCaptions
extends VBoxContainer
## Describes the sounds around the player in words, with an arrow to where each comes from. For
## players who cannot hear them. A `hud` widget, empty unless the setting is on.

const SETTING: StringName = &"setting.accessibility.captions"
const TEXT_SIZE: StringName = &"setting.accessibility.subtitle_size"
const GAP: int = 6
const WORLD_BUS: StringName = &"world"


## One sound on screen.
class Caption:
	extends PanelContainer
	var text: String = ""
	var left: float = 0.0
	var is_alarm: bool = false
	## Where it came from. Vector2.INF for sounds without a place.
	var at: Vector2 = Vector2.INF
	var arrow: AccessArrow = AccessArrow.new()

	func _init(words: String, font_size: int) -> void:
		text = words
		theme_type_variation = &"HudPanel"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_END
		var row: HBoxContainer = UiKit.row(10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		arrow.custom_minimum_size = Vector2.ONE * font_size
		row.add_child(arrow)
		var label: Label = UiKit.plain_label(words)
		label.add_theme_font_size_override(&"font_size", font_size)
		row.add_child(label)


var _tuning: TuningTable = Content.tuning(&"accessibility")
var _until_loops: float = 0.0
## Seconds until a sound that never ends is mentioned again, by ID.
var _loops_rest: Dictionary[StringName, float] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	var events: AudioEvents = Events.domain(&"audio") as AudioEvents
	events.world_sound_played.connect(_on_world_sound)
	events.direct_sound_played.connect(_on_direct_sound)
	Events.app.setting_changed.connect(_on_setting_changed)


func _process(delta: float) -> void:
	if not Settings.is_on(SETTING):
		return
	var player: Node2D = _player()
	for caption: Caption in get_children():
		caption.left -= delta
		caption.modulate.a = clampf(caption.left * _number("fade_per_second"), 0.0, 1.0)
		if caption.at.is_finite() and player != null:
			caption.arrow.direction = player.global_position.direction_to(caption.at)
		if caption.left <= 0.0:
			_remove(caption)
	_mention_loops(delta)


## The words on screen, from top to bottom. For tests.
func lines() -> PackedStringArray:
	var result: PackedStringArray = []
	for caption: Caption in get_children():
		result.append(caption.text)
	return result


func _on_direct_sound(def: AudioSoundDef) -> void:
	if Settings.is_on(SETTING):
		_show(def.id, AccessCaptionText.of(def.id), Vector2.INF)


func _on_world_sound(def: AudioSoundDef, at: Vector2, level: Layers.Level) -> void:
	if not Settings.is_on(SETTING) or AudioSystem.is_loop(Assets.sound(_file_of(def))):
		return
	_hear(def, at, level)


## What nobody with good ears would hear is not told here either.
func _hear(def: AudioSoundDef, at: Vector2, level: Layers.Level) -> void:
	var player: Node2D = _player()
	var words: String = AccessCaptionText.of(def.id)
	if words == "" or player == null:
		return
	if def.bus != WORLD_BUS:
		_show(def.id, words, Vector2.INF)
		return
	var distance: float = player.global_position.distance_to(at)
	if distance > Units.m(def.reach_m):
		return
	# Whatever comes from the player's own hands needs no telling.
	var is_own: bool = distance < Units.m(_number("own_m"))
	if is_own and not AccessCaptionText.is_alarm(def.id):
		return
	if AccessCaptionText.is_only_unseen(def.id) and _is_seen(at, level):
		return
	var steps: int = level - LevelBody.level_of(player)
	if steps != 0:
		var side: StringName = &"above" if steps > 0 else &"below"
		words = Localization.text(StringName("accessibility.caption." + side), {"text": words})
	elif distance > Units.m(def.reach_m) * _number("far_share"):
		words = Localization.text(&"accessibility.caption.far", {"text": words})
	_show(def.id, words, Vector2.INF if is_own else at)


func _show(sound: StringName, words: String, at: Vector2) -> void:
	if words == "":
		return
	var is_alarm: bool = AccessCaptionText.is_alarm(sound)
	var seconds: float = _number("alarm_seconds" if is_alarm else "seconds")
	for caption: Caption in get_children():
		if caption.text == words:
			caption.left = seconds
			caption.at = at
			return
	if get_child_count() >= _tuning.integer("captions.max_lines") and not _make_room(is_alarm):
		return
	var font_size: int = _tuning.integer("captions.size." + (Settings.value(TEXT_SIZE) as String))
	var added: Caption = Caption.new(words, font_size)
	added.left = seconds
	added.is_alarm = is_alarm
	added.at = at
	added.arrow.visible = at.is_finite()
	if is_alarm:
		added.theme_type_variation = &"ToastPanel"
	add_child(added)


## Takes the oldest away, but never a warning for something harmless.
func _make_room(for_alarm: bool) -> bool:
	for caption: Caption in get_children():
		if not caption.is_alarm:
			_remove(caption)
			return true
	if for_alarm:
		_remove(get_child(0) as Caption)
	return for_alarm


## A hum or a fire is told once when the player comes into its reach, and now and then after.
func _mention_loops(delta: float) -> void:
	for id: StringName in _loops_rest.keys():
		_loops_rest[id] -= delta
		if _loops_rest[id] <= 0.0:
			_loops_rest.erase(id)
	_until_loops -= delta
	var audio: AudioSystem = Services.audio as AudioSystem
	if _until_loops > 0.0 or audio == null or _player() == null:
		return
	_until_loops = _number("loop_check_seconds")
	for voice: AudioVoice in audio.voices().values():
		if not voice.loops or voice.volume <= 0.0 or _loops_rest.has(voice.def.id):
			continue
		var place: Vector2 = voice.player.global_position
		if _player().global_position.distance_to(place) <= Units.m(voice.def.reach_m):
			_loops_rest[voice.def.id] = _number("loop_rest_seconds")
			_hear(voice.def, place, voice.level)


## Any of its files: they all loop, or none does.
func _file_of(def: AudioSoundDef) -> StringName:
	return def.id if def.variants.is_empty() else def.variants[0]


func _is_seen(at: Vector2, level: Layers.Level) -> bool:
	var senses: SensesSystem = SensesSystem.current(get_tree())
	return senses != null and senses.field.sees(senses, at, level, senses.light_at(at, level).x)


func _on_setting_changed(id: StringName, _value: Variant) -> void:
	if id == SETTING:
		for caption: Caption in get_children():
			_remove(caption)


func _remove(caption: Caption) -> void:
	remove_child(caption)
	caption.queue_free()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


func _number(key: String) -> float:
	return _tuning.number("captions." + key)
