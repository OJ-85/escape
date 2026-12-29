class_name UiBrightnessScreen
extends UiPageScreen
## Asks for the brightness once, before the first run, with a picture to judge it by.

## Exists once the question was answered. Not a setting, because nobody would want to change it.
const ANSWERED: String = "user://brightness_asked"
const BRIGHTNESS: StringName = &"setting.video.brightness"
const SHADER: Shader = preload("res://game/ui/menus/ui_brightness.gdshader")
const PICTURE: Vector2 = Vector2(960.0, 400.0)

var _material: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	super._init()
	screen_id = &"brightness"
	title_key = &"graphics.brightness.title"
	_material.shader = SHADER


static func is_due() -> bool:
	return not FileAccess.file_exists(ANSWERED)


func close() -> void:
	var mark: FileAccess = FileAccess.open(ANSWERED, FileAccess.WRITE)
	if mark == null or Settings.save_file() != OK:
		push_warning("The settings could not be saved")
	super.close()


func _process(delta: float) -> void:
	super(delta)
	_material.set_shader_parameter(&"brightness", Settings.number(BRIGHTNESS))


func _body() -> Control:
	var body: VBoxContainer = UiKit.column(28)
	var help: Label = UiKit.label("graphics.brightness.help")
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(help)
	var picture: ColorRect = ColorRect.new()
	picture.custom_minimum_size = PICTURE
	picture.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	picture.material = _material
	body.add_child(picture)
	var def: SettingDef = Content.registry(&"settings").get_def(BRIGHTNESS) as SettingDef
	var row: UiRow = UiSettingRow.create(def)
	row.custom_minimum_size.x = PICTURE.x
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(row)
	var done: Button = UiKit.button("graphics.brightness.done", close)
	done.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(done)
	return body
