class_name DemoMoreScreen
extends UiScreen
## Says what the full game has. The wishlist button is there once the store page exists: put
## its address into content/tuning/demo.json.

const WIDTH: float = 900.0


func _init() -> void:
	super._init()
	screen_id = &"demo_more"
	can_go_back = false


static func store_url() -> String:
	return Content.tuning(&"demo").table("store")["url"] as String


func _build() -> void:
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(centre)
	var column: VBoxContainer = UiKit.column(14)
	column.custom_minimum_size.x = WIDTH
	centre.add_child(column)
	column.add_child(UiKit.label("demo.more.title", UiKit.TITLE))
	for key: String in ["demo.more.body", "demo.more.thanks"]:
		var line: Label = UiKit.label(key)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(line)
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 24.0
	column.add_child(gap)
	if store_url() != "":
		_add_button(column, "demo.more.wishlist", func() -> void: OS.shell_open(store_url()))
	_add_button(column, "demo.more.go_on", close)


func _add_button(column: VBoxContainer, key: String, action: Callable) -> void:
	var button: Button = UiKit.button(key, action, UiKit.LIST_BUTTON)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(button)
