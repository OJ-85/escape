class_name DialogueScreen
extends UiScreen
## Shows a running conversation at the bottom of the screen: the speaker, the line and the
## answers. Everything on it works with a mouse, a keyboard or a gamepad.

const REVEAL: StringName = &"setting.accessibility.text_reveal"
const TEXT_SIZE: StringName = &"setting.accessibility.subtitle_size"
const WIDTH: float = 1100.0
const TEXT_HEIGHT: float = 90.0
const BOTTOM_MARGIN: float = 60.0
const DIM: float = 0.35

var runner: DialogueRunner = null

var _panel: PanelContainer
var _words: VBoxContainer
var _face: Portrait
var _player: Portrait
var _speaker: Label = null
var _text: Label = null
var _answers: VBoxContainer = null
var _shown: Dictionary = {}
var _revealed: float = 0.0
## The press that opened the conversation must not also answer it.
var _ready_for_input: bool = false


static func create(dialogue_runner: DialogueRunner) -> DialogueScreen:
	var screen: DialogueScreen = DialogueScreen.new()
	screen.runner = dialogue_runner
	screen.screen_id = &"dialogue"
	return screen


func _build() -> void:
	# A conversation is left by what it offers.
	content.add_to_group(UiPrompt.WAY_BACK)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, DIM)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_clicked)
	content.add_child(dim)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"DialogPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_top = -BOTTOM_MARGIN
	_panel.offset_bottom = -BOTTOM_MARGIN
	content.add_child(_panel)
	var row := UiKit.row(24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	_face = Portrait.new()
	row.add_child(_face)
	_words = UiKit.column(14)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_words)
	_player = Portrait.new()
	_player.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(_player)
	content.resized.connect(_fit_dialogue)
	# Wrapping settles after the first sort. Shrink again when the label
	# no longer needs the provisional height of a one-word column.
	_panel.minimum_size_changed.connect(_panel.reset_size)
	_speaker = UiKit.label("", UiKit.SECTION)
	_text = UiKit.label("")
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, TEXT_HEIGHT)
	var size_name: String = Settings.value(TEXT_SIZE) as String
	var font_size: int = Content.tuning(&"ui").integer("subtitles.size." + size_name)
	_text.add_theme_font_size_override(&"font_size", font_size)
	_answers = UiKit.column(4)
	_words.add_child(_speaker)
	_words.add_child(_text)
	_words.add_child(_answers)
	show_now()


func _fit_dialogue() -> void:
	var room := content.size.x
	var side := clampf((room - WIDTH) * .38, 156., 296.)
	_face.custom_minimum_size = Vector2(side, side * 1.22)
	_player.custom_minimum_size = Vector2(side * .5, side * .62)
	# Keep the full subtitle width where possible. On a handheld let the
	# text wrap inside the frame before the answers start to run off it.
	var pictures := side + 24 if _face.visible else 0.
	if _player.visible:
		pictures += side * .5 + 24
	_words.custom_minimum_size.x = clampf(room - pictures - 156., 220., WIDTH)
	_panel.reset_size()


func _process(delta: float) -> void:
	if not _ready_for_input:
		_ready_for_input = not (
			Input.is_action_pressed(&"interact") or Input.is_action_pressed(&"ui_accept")
		)
	if not is_revealed():
		_revealed += delta * Content.tuning(&"dialogue").number("reveal_characters_per_second")
		_apply_reveal()
	super(delta)


## `interact` started the conversation, so it also carries it on.
func _unhandled_input(event: InputEvent) -> void:
	if is_active() and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		var focused: Button = get_viewport().gui_get_focus_owner() as Button
		if focused != null and is_ancestor_of(focused):
			focused.pressed.emit()
		return
	super(event)


func is_revealed() -> bool:
	return _text.visible_characters < 0


## Shows the whole line first, and goes on with the next press.
func proceed() -> void:
	if not _ready_for_input:
		return
	if not is_revealed():
		_finish_reveal()
		return
	runner.advance()
	show_now()


func answer(index: int) -> void:
	if not _ready_for_input:
		return
	if not is_revealed():
		_finish_reveal()
		return
	runner.choose(index)
	show_now()


## Going back takes the answer that just leaves. If there is none, the player has to choose.
func _back() -> void:
	var leaving: int = runner.leaving_choice()
	if leaving >= 0:
		answer(leaving)
	elif runner.choices.is_empty():
		proceed()


func show_now() -> void:
	if runner.is_over:
		close()
		return
	# Back from a topic, the last line still stands.
	if not is_same(_shown, runner.line):
		_shown = runner.line
		_show_line()
	for old: Node in _answers.get_children():
		_answers.remove_child(old)
		old.queue_free()
	if runner.choices.is_empty():
		_add_button("dialogue.continue", proceed)
	for index: int in runner.choices.size():
		_add_button(runner.choices[index]["text_key"] as String, answer.bind(index))
	_player.visible = not runner.choices.is_empty()
	if _player.visible:
		_player.pose(&"sprite.portraits.player")
	_face.visible = runner.speaker() != &""
	_fit_dialogue()
	focus_something()


func _show_line() -> void:
	var speaker: StringName = runner.speaker()
	# Kept while empty, so the text does not jump.
	_speaker.text = ""
	if speaker != &"":
		var npc := Content.registry(&"npcs").get_def(speaker) as NpcDef
		_speaker.text = npc.name_key
		_face.pose(picture(npc, runner.def, runner.line["text_key"] as String))
	_text.text = runner.line["text_key"] as String
	_revealed = 0.0
	_text.visible_characters = 0 if Settings.is_on(REVEAL) else -1


func _apply_reveal() -> void:
	if _revealed >= _text.get_total_character_count():
		_finish_reveal()
	else:
		_text.visible_characters = int(_revealed)


func _finish_reveal() -> void:
	_text.visible_characters = -1


func _add_button(text_key: String, action: Callable) -> void:
	var button: Button = UiKit.button(text_key, action)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_answers.add_child(button)


func _on_clicked(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if runner.choices.is_empty() or not is_revealed():
			proceed()


# Use the authored line, independent of the language, rather than guessing
# from punctuation or deciding the speaker's mood from player statistics.
static func picture(npc: NpcDef, talk: DialogueDef, key: String) -> StringName:
	if talk.mode == DialogueDef.RADIO or npc.id == &"npc.act1.wren":
		return &"sprite.portraits.radio"
	# The relay encounter has a separate speaker ID. The later cast can
	# supply a face there without changing any of the earlier calls.
	if npc.id == &"npc.main.wren" and talk.npc != npc.id:
		return &"sprite.portraits.radio"
	if npc.portrait == &"":
		return &"sprite.portraits.stranger"
	var mood := ""
	match key:
		"act1.calloway.first_3", "act1.calloway_key.a_3", "act1.calloway.ankle_1":
			mood = "_afraid"
		"act1.calloway.gate_1", "act1.calloway_key.a_2":
			mood = "_angry"
		"act1.dunn.first_1":
			mood = "_angry"
		"act1.job_shop_done.a_2":
			mood = "_afraid"
		"act1.haddad.cure_1", "act1.job_clinic_done.a_1":
			mood = "_angry"
		"act1.haddad.spread_2", "act1.job_clinic.a_2", "act1.job_clinic_done.a_2":
			mood = "_afraid"
		"act1.marsh.first_2", "act1.marsh.she_1", "act1.marsh.stay_1":
			mood = "_afraid"
		"act1.marsh.how_4", "act1.marsh.how_5":
			mood = "_angry"
		"millrace.pruitt.infected", "millrace.pruitt.dark_1", "jobs.holdouts_clear_school.offer":
			mood = "_afraid"
		"millrace.pruitt.home_2", "jobs.holdouts_hunt_shrieker.offer":
			mood = "_angry"
		"companions.teo.first_3", "companions.teo.need", "aftermath.teo.other_2":
			mood = "_afraid"
		"companions.teo.story_2", "aftermath.teo.wren_2":
			mood = "_angry"
	var pose := StringName(String(npc.portrait) + mood)
	return pose if Assets.has(pose) else npc.portrait


class Portrait:
	extends Control
	# Painted bounds, two lids and the shadow from the cheek below.
	const FRAMES := {
		"act1_calloway":
		[
			Rect2(136, 172, 506, 622),
			Rect2(399, 319, 39, 14),
			Rect2(472, 317, 28, 14),
			Color("543423")
		],
		"act1_calloway_afraid":
		[
			Rect2(215, 262, 356, 429),
			Rect2(395, 360, 26, 15),
			Rect2(446, 360, 19, 15),
			Color("714832")
		],
		"act1_calloway_angry":
		[
			Rect2(210, 293, 375, 458),
			Rect2(403, 407, 32, 12),
			Rect2(459, 406, 23, 12),
			Color("69412d")
		],
		"act1_dunn":
		[
			Rect2(123, 161, 521, 635),
			Rect2(391, 300, 38, 10),
			Rect2(466, 295, 27, 10),
			Color("714c38")
		],
		"act1_dunn_afraid":
		[
			Rect2(205, 258, 368, 437),
			Rect2(395, 349, 24, 14),
			Rect2(444, 346, 18, 14),
			Color("875a44")
		],
		"act1_dunn_angry":
		[
			Rect2(208, 269, 361, 437),
			Rect2(398, 376, 24, 7),
			Rect2(443, 373, 19, 7),
			Color("744937")
		],
		"act1_haddad":
		[
			Rect2(139, 162, 505, 626),
			Rect2(406, 298, 39, 13),
			Rect2(478, 295, 27, 13),
			Color("4f3020")
		],
		"act1_haddad_afraid":
		[
			Rect2(246, 250, 380, 464),
			Rect2(443, 346, 27, 16),
			Rect2(496, 344, 19, 16),
			Color("7a4c35")
		],
		"act1_haddad_angry":
		[
			Rect2(221, 254, 357, 439),
			Rect2(411, 355, 23, 10),
			Rect2(459, 354, 17, 10),
			Color("734a34")
		],
		"act1_marsh":
		[
			Rect2(126, 160, 515, 644),
			Rect2(386, 293, 36, 13),
			Rect2(450, 288, 25, 13),
			Color("825c48")
		],
		"act1_marsh_afraid":
		[
			Rect2(182, 253, 387, 478),
			Rect2(379, 348, 23, 13),
			Rect2(422, 347, 18, 13),
			Color("8f6f5e")
		],
		"act1_marsh_angry":
		[
			Rect2(194, 234, 388, 481),
			Rect2(392, 343, 24, 9),
			Rect2(437, 337, 18, 9),
			Color("885d49")
		],
		"companions_teo":
		[
			Rect2(131, 162, 512, 640),
			Rect2(379, 310, 36, 13),
			Rect2(447, 302, 29, 13),
			Color("633d29")
		],
		"companions_teo_afraid":
		[
			Rect2(215, 251, 361, 449),
			Rect2(388, 354, 24, 12),
			Rect2(436, 350, 19, 12),
			Color("8d5e44")
		],
		"companions_teo_angry":
		[
			Rect2(211, 252, 358, 438),
			Rect2(383, 361, 26, 7),
			Rect2(432, 356, 19, 7),
			Color("7d553a")
		],
		"millrace_pruitt":
		[
			Rect2(123, 158, 521, 647),
			Rect2(397, 308, 36, 13),
			Rect2(467, 306, 26, 13),
			Color("5a3423")
		],
		"millrace_pruitt_afraid":
		[
			Rect2(193, 240, 372, 463),
			Rect2(387, 349, 24, 13),
			Rect2(437, 347, 18, 13),
			Color("7c4a32")
		],
		"millrace_pruitt_angry":
		[
			Rect2(176, 231, 394, 482),
			Rect2(387, 348, 27, 10),
			Rect2(438, 346, 19, 10),
			Color("683e2b")
		],
		"side_garrick":
		[
			Rect2(127, 163, 512, 630),
			Rect2(386, 294, 35, 11),
			Rect2(452, 294, 25, 11),
			Color("6c432b")
		],
		"side_ines":
		[
			Rect2(132, 162, 508, 629),
			Rect2(382, 301, 39, 13),
			Rect2(449, 295, 30, 13),
			Color("704b3b")
		],
		"side_lorne":
		[
			Rect2(140, 177, 496, 616),
			Rect2(401, 315, 39, 13),
			Rect2(467, 313, 27, 13),
			Color("684a37")
		],
	}
	var _paint: Texture2D
	var _frame: Rect2
	var _key: String
	var _time := 0.

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func pose(id: StringName) -> void:
		_key = String(id).trim_prefix("sprite.portraits.")
		_paint = Assets.texture(id)
		_frame = Rect2(120, 128, 528, 688)
		if FRAMES.has(_key):
			_frame = FRAMES[_key][0] as Rect2
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		if UiMotion.quiet():
			# Switching the setting during a blink must leave the eyes open.
			if _time != 0.:
				_time = 0.
				queue_redraw()
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		if not _paint:
			return
		var fit := minf(size.x / _frame.size.x, size.y / _frame.size.y)
		var origin := (size - _frame.size * fit) * .5
		var box := Rect2(origin, _frame.size * fit)
		var body := _key != "radio" and _key != "stranger"
		var breath := sin(_time * 1.7) if body else 0.
		var light := .96 + .04 * sin(_time * 1.27)
		var ink := Color(light, light, .98, 1)
		draw_texture_rect_region(
			_paint, Rect2(box.position + Vector2(4, 5), box.size), _frame, Color(0, 0, 0, .6)
		)
		box.position.y -= 2.4 * breath
		draw_texture_rect_region(_paint, box, _frame, ink)
		if not FRAMES.has(_key) or fmod(_time, 4.65) < 4.51:
			return
		draw_set_transform(box.position - _frame.position * fit, 0., Vector2.ONE * fit)
		var features: Array = FRAMES[_key]
		for eye: Rect2 in [features[1], features[2]]:
			_lid(eye, (features[3] as Color) * ink)

	func _lid(eye: Rect2, skin: Color) -> void:
		var centre := eye.get_center()
		var left := Vector2(eye.position.x, centre.y)
		var right := Vector2(eye.end.x, centre.y)
		var lid := PackedVector2Array()
		for i: int in 16:
			lid.append(centre + Vector2.from_angle(i * TAU / 16.) * eye.size * .5)
		draw_colored_polygon(lid, skin)
		draw_polyline(
			PackedVector2Array([left, centre + Vector2(0, eye.size.y * .28), right]),
			skin.darkened(.72),
			3.,
			true
		)
