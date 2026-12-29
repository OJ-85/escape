class_name EndingView
extends Control
## The picture behind a slide, or the drawn skyline when the slide has none.

var _backdrop: EndingBackdrop = EndingBackdrop.new()
var _picture: TextureRect = TextureRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)


func dim(brightness: float) -> void:
	_backdrop.set_brightness(brightness)
	_picture.modulate = Color(brightness, brightness, brightness)


func show_slide(slide: EndingSlide, fade: float = fade_seconds()) -> void:
	var has_picture: bool = slide.image != &"" and Assets.has(slide.image)
	_picture.texture = Assets.texture(slide.image) if has_picture else null
	_backdrop.set_mood(slide.mood, fade)


static func fade_seconds() -> float:
	return Content.tuning(&"escape").number("slides.fade_seconds")
