class_name UiBackdrop
extends ColorRect
## The Line. One texture holds the watchtowers and a separate foreground cutout.

const SHADER: Shader = preload("res://game/ui/menus/ui_backdrop.gdshader")
const DIMMED := 0.3
const DIM_PER_SECOND := 6.0

var dimmed := false
var _seconds := 0.0
var _brightness := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"line", Assets.texture(&"sprite.screens.main_menu"))
	look.set_shader_parameter(&"act", UiBackdropJourney.new().act())
	look.set_shader_parameter(&"ui_scale", Settings.number(UiLayer.SCALE))
	Events.app.setting_changed.connect(_setting)
	material = look
	resized.connect(
		func() -> void: look.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))
	)


func _setting(key: StringName, value: Variant) -> void:
	if key == UiLayer.SCALE:
		(material as ShaderMaterial).set_shader_parameter(&"ui_scale", float(value))


func _process(delta: float) -> void:
	var quiet := UiMotion.quiet()
	var target := DIMMED if dimmed else 1.0
	if quiet and target == _brightness:
		return
	if not quiet:
		_seconds += delta
	_brightness = target if quiet else move_toward(_brightness, target, delta * DIM_PER_SECOND)
	var look := material as ShaderMaterial
	look.set_shader_parameter(&"seconds", _seconds)
	look.set_shader_parameter(&"brightness", _brightness)


## A translated name sizes the sign. Its iron edges reach into the free
## margin, without displacing any buttons on smaller screens.
static func title() -> Label:
	var label := UiKit.label("ui.title", UiKit.TITLE)
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var plate := TextureRect.new()
	plate.name = "Plate"
	var patch := AtlasTexture.new()
	patch.atlas = Assets.texture(&"sprite.screens.logo")
	patch.region = Rect2(481, 222, 1086, 324)
	plate.texture = patch
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.show_behind_parent = true
	label.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.offset_left = -56
	plate.offset_right = 38
	plate.offset_top = 9
	plate.offset_bottom = 6
	return label


static func loss() -> TextureRect:
	var helmet := TextureRect.new()
	var patch := AtlasTexture.new()
	patch.atlas = Assets.texture(&"sprite.screens.death")
	patch.region = Rect2(2460, 810, 724, 543)
	helmet.texture = patch
	helmet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	helmet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	helmet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	helmet.anchor_left = .30
	helmet.anchor_right = .70
	helmet.anchor_top = .03
	helmet.anchor_bottom = .21
	return helmet
