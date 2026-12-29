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

var _view: EndingView = EndingView.new()
## What this ending has unlocked.
var _is_first: bool = false
var _mementos: Array[StringName] = []


func ending_setup(ending_id: StringName) -> void:
	outcome = EscapeOutcome.of_ending(ending_id)
	var record: EndingRecord = EndingRecord.current()
	var had_escaped: bool = record.has_escaped()
	_mementos = record.note(outcome)
	_is_first = record.has_escaped() and not had_escaped


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	root.add_child(_view)
	if outcome == null:
		outcome = EscapeOutcome.of_ending(EscapeSystem.ASH)
	# The world that was left silences the music as it closes, so ask for it after that.
	_play_music.call_deferred()
	if outcome.slides.is_empty():
		show_summary()
		return
	slides = EndingSlidesScreen.create(outcome.slides)
	slides.turned.connect(_view.show_slide)
	slides.closed.connect(show_summary)
	_view.show_slide(outcome.slides[0], 0.0)
	root.add_child(slides)


func show_summary() -> void:
	slides = null
	_view.dim(DIMMED)
	summary = EndingSummaryScreen.create(outcome)
	summary.closed.connect(_after_summary)
	root.add_child(summary)


## The credits roll for whoever has finished the story, and not for whoever may take it up again.
func _after_summary() -> void:
	summary = null
	if not EndingSummaryScreen.has_credits(outcome):
		_open_menu()
		return
	var credits: CreditsScreen = CreditsScreen.new()
	credits.closed.connect(_after_credits)
	root.add_child(credits)


func _after_credits() -> void:
	if not _is_first and _mementos.is_empty():
		_open_menu()
		return
	var unlocks: UnlocksScreen = UnlocksScreen.create(_is_first, _mementos)
	unlocks.closed.connect(_open_menu)
	root.add_child(unlocks)


func _open_menu() -> void:
	(Services.other(&"flow") as FlowService).open_menu()


func _play_music() -> void:
	var def: EndingDef = EndingDef.find(outcome.ending_id)
	var is_out: bool = def != null and def.escaped
	Services.audio.set_music_suite(&"music.ending" if is_out else &"music.den")
	Services.audio.set_music_layer(&"explore", 1.0)
