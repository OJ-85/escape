extends Node
## Shows an ending on its own. Change the exports, or set them from a golden screenshot.

@export var ending: StringName = &"ash"
@export var slide: int = 0
@export var carrier: bool = false
@export var cauterize: StringName = &"lands"
@export var survivors: Array[StringName] = []
@export var summary: bool = false

var _shown: EndingScreen = null


func _ready() -> void:
	GameFlow.force(GameFlow.State.ENDING)
	_show()


func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	ending = StringName(params.get("ending", "ash") as String)
	slide = int(params.get("slide", 0.0) as float)
	carrier = params.get("carrier", false) as bool
	cauterize = StringName(params.get("cauterize", "lands") as String)
	survivors.assign(params.get("survivors", []) as Array)
	summary = params.get("summary", false) as bool
	_show()
	if not summary:
		_shown.slides.reveal_now()


func _show() -> void:
	if _shown != null:
		_shown.free()
	var outcome: EscapeOutcome = EscapeOutcome.new()
	outcome.ending_id = ending
	outcome.day = 31
	outcome.is_carrier = carrier
	outcome.cauterize = cauterize
	outcome.survivors = survivors
	outcome.resolve()
	outcome.slides = outcome.slides.slice(slide)
	_shown = EndingScreen.new()
	_shown.outcome = outcome
	add_child(_shown)
	if summary:
		_shown.slides.close()
