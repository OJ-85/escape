class_name LicencesScreen
extends UiPageScreen
## The licences of everything in the game that others have made. They ask to be shown.

const WIDTH: float = 980.0


## The text of one of them.
class TextPage:
	extends UiPageScreen
	var text: String = ""
	var scroll: ScrollContainer = null

	func _body() -> Control:
		var label: Label = UiKit.plain_label(text, UiKit.CAPTION)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rows: VBoxContainer = UiKit.column(0)
		rows.add_child(label)
		scroll = UiPageScreen.scroll_list(rows)
		return scroll

	func _process(delta: float) -> void:
		super(delta)
		var way: float = Input.get_axis(&"ui_up", &"ui_down")
		var speed: float = Content.tuning(&"endings").number("licences.pixels_per_second")
		scroll.scroll_vertical += roundi(way * speed * delta)


func _init() -> void:
	super()
	screen_id = &"licences"
	title_key = &"credits.licences"


func _body() -> Control:
	var rows: VBoxContainer = UiKit.column(4)
	for licence: Dictionary in CreditsData.licences():
		var button: Button = UiKit.button("", _open.bind(licence), UiKit.LIST_BUTTON)
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = licence["name"] as String
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rows.add_child(button)
	return scroll_list(rows)


func _open(licence: Dictionary) -> void:
	var page: TextPage = TextPage.new()
	page.screen_id = &"licence"
	page.title_key = &"credits.licence"
	page.text = "%s\n\n%s" % [licence["name"], licence["text"]]
	push(page)
