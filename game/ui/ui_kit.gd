class_name UiKit
extends RefCounted
## Small builders, so that every screen gets the same look, sounds and focus behaviour.
## Looks come from type variations in game/ui/theme/base_theme.tres.

const TITLE: StringName = &"TitleLabel"
const HEADING: StringName = &"HeadingLabel"
const SECTION: StringName = &"SectionLabel"
const STRONG: StringName = &"StrongLabel"
const CAPTION: StringName = &"CaptionLabel"
const LIST_BUTTON: StringName = &"ListButton"

const SOUND_MOVE: StringName = &"sfx.ui.move"
const SOUND_ACCEPT: StringName = &"sfx.ui.accept"
const SOUND_BACK: StringName = &"sfx.ui.back"


static func label(text_key: String, variation: StringName = &"") -> Label:
	var node: Label = Label.new()
	node.text = text_key
	node.theme_type_variation = variation
	return node


## Text that is already translated or needs no translation, such as a number.
static func plain_label(text: String, variation: StringName = &"") -> Label:
	var node: Label = label(text, variation)
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return node


static func button(text_key: String, action: Callable, variation: StringName = &"") -> Button:
	var node: Button = Button.new()
	node.text = text_key
	node.theme_type_variation = variation
	node.pressed.connect(Services.audio.play_ui.bind(SOUND_ACCEPT))
	node.pressed.connect(action)
	focus_on_hover(node)
	return node


## For a button in a list of a fixed width: a long text goes on in a second line.
static func let_wrap(node: Button) -> Button:
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node


## One highlight for mouse and gamepad: pointing at a control focuses it.
static func focus_on_hover(control: Control) -> void:
	control.mouse_entered.connect(
		func() -> void:
			if control.focus_mode != Control.FOCUS_NONE:
				control.grab_focus()
	)


static func column(gap: int) -> VBoxContainer:
	var node: VBoxContainer = VBoxContainer.new()
	node.add_theme_constant_override(&"separation", gap)
	return node


static func row(gap: int) -> HBoxContainer:
	var node: HBoxContainer = HBoxContainer.new()
	node.add_theme_constant_override(&"separation", gap)
	return node


static func margins(horizontal: int, vertical: int) -> MarginContainer:
	var node: MarginContainer = MarginContainer.new()
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.add_theme_constant_override(&"margin_left", horizontal)
	node.add_theme_constant_override(&"margin_right", horizontal)
	node.add_theme_constant_override(&"margin_top", vertical)
	node.add_theme_constant_override(&"margin_bottom", vertical)
	return node


## The first control below a node, or the node itself, that can take the focus now.
static func first_focus(node: Node) -> Control:
	var control: Control = node as Control
	if control != null:
		if not control.visible:
			return null
		var button_node: BaseButton = control as BaseButton
		var usable: bool = button_node == null or not button_node.disabled
		if control.focus_mode == Control.FOCUS_ALL and usable and not control is ScrollContainer:
			return control
	for child: Node in node.get_children():
		var found: Control = first_focus(child)
		if found != null:
			return found
	return null


## True once for a press in a direction. A stick sends many events for one push.
static func is_pressed_once(event: InputEvent, action: StringName) -> bool:
	if event is InputEventJoypadMotion:
		return event.is_action_pressed(action) and Input.is_action_just_pressed(action)
	return event.is_action_pressed(action, true)
