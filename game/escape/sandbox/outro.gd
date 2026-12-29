extends Node
## The screens after an ending, one at a time: credits, unlocks, ways_out or licences.

const RECORD: String = "user://sandbox_endings.cfg"

@export var screen: StringName = &"credits"
@export var scrolled: float = 0.0

var _layer: UiLayer = null
var _usual_path: String = ""
var _still: bool = false


func _ready() -> void:
	GameFlow.force(GameFlow.State.ENDING)
	_show()


func _exit_tree() -> void:
	if _usual_path != "":
		DirAccess.remove_absolute(RECORD)
		EndingRecord.current().path = _usual_path
		EndingRecord.current().load_file()


func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	_still = true
	screen = StringName(params["screen"] as String)
	scrolled = params.get("scrolled", 0.0) as float
	_show()


func _show() -> void:
	if _layer != null:
		_layer.free()
	_layer = UiLayer.new()
	add_child(_layer)
	var view: EndingView = EndingView.new()
	_layer.root.add_child(view)
	view.show_slide(EndingDef.find(&"under").pages[0], 0.0)
	view.dim(EndingScreen.DIMMED)
	match screen:
		&"credits":
			var credits: CreditsScreen = CreditsScreen.new()
			credits.start_at = scrolled
			credits.rolls = not _still
			_layer.root.add_child(credits)
		&"unlocks":
			var mementos: Array[StringName] = [&"under"]
			_layer.root.add_child(UnlocksScreen.create(true, mementos))
		&"ways_out":
			_make_up_a_record()
			_layer.root.add_child(WaysOutScreen.new())
		&"licences":
			_layer.root.add_child(LicencesScreen.new())


## In a file of its own, so that the player's stays as it is.
func _make_up_a_record() -> void:
	var record: EndingRecord = EndingRecord.current()
	if _usual_path == "":
		_usual_path = record.path
	record.path = RECORD
	DirAccess.remove_absolute(RECORD)
	record.load_file()
	for id: StringName in [&"under", &"under", &"ash"]:
		var outcome: EscapeOutcome = EscapeOutcome.new()
		outcome.ending_id = id
		outcome.day = 34
		outcome.resolve()
		record.note(outcome)
