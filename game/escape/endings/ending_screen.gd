class_name EndingScreen
extends UiLayer
## What comes after the end of a run: the slides, then how it went. Registered as
## `scenes/ending`, so the flow service opens it.

const LAYER: int = 40
## How bright the view stays behind the summary.
const DIMMED: float = 0.4

var outcome: EscapeOutcome = null
var slides: EndingSlidesScreen = null
var summary: EndingSummaryScreen = null

var _backdrop: EndingBackdrop = EndingBackdrop.new()
var _picture: TextureRect = TextureRect.new()


func ending_setup(ending_id: StringName) -> void:
	outcome = EscapeOutcome.of_ending(ending_id)


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	root.add_child(_backdrop)
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_picture)
	if outcome == null:
		outcome = EscapeOutcome.of_ending(EscapeSystem.ASH)
	# The world that was left silences the music as it closes, so ask for it after that.
	_play_music.call_deferred()
	if outcome.slides.is_empty():
		show_summary()
		return
	slides = EndingSlidesScreen.create(outcome.slides)
	slides.turned.connect(_show_view)
	slides.closed.connect(show_summary)
	_show_view(outcome.slides[0], 0.0)
	root.add_child(slides)


func show_summary() -> void:
	slides = null
	_backdrop.set_brightness(DIMMED)
	_picture.modulate = Color(DIMMED, DIMMED, DIMMED)
	summary = EndingSummaryScreen.create(outcome)
	root.add_child(summary)


func _play_music() -> void:
	var def: EndingDef = EndingDef.find(outcome.ending_id)
	var is_out: bool = def != null and def.escaped
	Services.audio.set_music_suite(&"music.ending" if is_out else &"music.den")
	Services.audio.set_music_layer(&"explore", 1.0)


func _show_view(slide: EndingSlide, fade: float = _fade_seconds()) -> void:
	var has_picture: bool = slide.image != &"" and Assets.has(slide.image)
	_picture.texture = Assets.texture(slide.image) if has_picture else null
	_backdrop.set_mood(slide.mood, fade)


static func _fade_seconds() -> float:
	return Content.tuning(&"escape").number("slides.fade_seconds")
