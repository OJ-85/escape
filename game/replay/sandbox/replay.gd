extends Node
## The screens of the replay feature with made-up runs, one at a time: past, run, summary, seed
## or setup.

const ARCHIVE: String = "user://sandbox_runs.save"

@export var screen: StringName = &"past"

var _layer: UiLayer = null
var _usual_path: String = ""


static func made_up(ending: StringName, day: int, mode: StringName, plus: int) -> ReplayRun:
	var run: ReplayRun = ReplayRun.new()
	run.ending = ending
	run.day = day
	run.mode = mode
	run.plus = plus
	run.run_seed = 3141592653
	run.playtime_seconds = 61500.0
	run.metres = 74300.0
	run.counts = {
		ReplayStats.INFECTED: 412,
		ReplayStats.PEOPLE: 19,
		ReplayStats.SEARCHED: 287,
		ReplayStats.CRAFTED: 96,
		ReplayStats.DENS: 7,
		ReplayStats.QUESTS: 23,
		ReplayStats.DEATHS: 4,
	}
	run.perks = ["perk.long_wind", "perk.heavy_hands", "perk.steady_hands"]
	return run


func _ready() -> void:
	GameFlow.force(GameFlow.State.MENU)
	var service: ReplayService = ReplayService.current()
	_usual_path = service.archive.path
	service.archive.path = ARCHIVE
	SaveFile.delete(ARCHIVE)
	service.archive.load_file()
	service.archive.add(made_up(&"stay", 21, &"standard", 0))
	service.archive.add(made_up(&"river", 28, &"standard", 0))
	service.archive.add(made_up(&"under", 24, &"harsh", 1))
	_show()


func _exit_tree() -> void:
	var service: ReplayService = ReplayService.current()
	SaveFile.delete(ARCHIVE)
	service.archive.path = _usual_path
	service.archive.load_file()
	service.finished = null
	service.next_carry = null
	UiRun.next_seed = UiRun.ANY_SEED


func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	UiService.current().use_keyboard()
	screen = StringName(params["screen"] as String)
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
	var run: ReplayRun = ReplayService.current().archive.runs()[0]
	match screen:
		&"past":
			_layer.root.add_child(ReplayPastScreen.new())
		&"run":
			_layer.root.add_child(ReplayRunScreen.create(run))
		&"summary":
			var outcome: EscapeOutcome = EscapeOutcome.new()
			outcome.ending_id = run.ending
			outcome.day = run.day
			ReplayService.current().finished = run
			_layer.root.add_child(EndingSummaryScreen.create(outcome))
		&"seed":
			_layer.root.add_child(ReplaySeedScreen.create(run.code()))
		&"setup":
			_layer.root.add_child(UiRunSetupScreen.create(&"slot_1"))
