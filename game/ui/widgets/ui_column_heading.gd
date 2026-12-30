class_name UiColumnHeading
extends Label
## A heading in a narrow column. It wraps between words, and a word that is too long makes the
## letters smaller, because a word broken in the middle is hard to read.

## The least that it shrinks to.
const LEAST: float = 0.6

var _normal_size: int = 0


## For text that is already translated.
static func create(shown: String) -> UiColumnHeading:
	var heading: UiColumnHeading = UiColumnHeading.new()
	heading.text = shown
	return heading


func _init() -> void:
	theme_type_variation = UiKit.HEADING
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Later in the same frame, because at first it has neither its look nor its width.
	resized.connect(_fit, CONNECT_DEFERRED)


func _fit() -> void:
	if _normal_size == 0:
		_normal_size = get_theme_font_size(&"font_size")
	var font: Font = get_theme_font(&"font")
	var widest: float = 1.0
	for word: String in text.split(" "):
		var line: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _normal_size)
		widest = maxf(widest, line.x)
	var fitting: int = floori(_normal_size * clampf(size.x / widest, LEAST, 1.0))
	# Smaller letters resize the label again, so this must come to an end.
	if fitting != get_theme_font_size(&"font_size"):
		add_theme_font_size_override(&"font_size", fitting)
