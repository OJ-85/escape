class_name DeathScreen
extends UiLayer
## Shown over the world after a death: what it costs, and the way to the next dawn. With one
## life it is the end of the run.

const LAYER: int = 90
const WIDTH: float = 760.0
const DIM: float = 0.86

var _shade: ColorRect = ColorRect.new()
var _screen: UiScreen = UiScreen.new()
var _is_waking: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	_shade.color = Color(0.03, 0.033, 0.036, DIM)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_shade)
	_screen.content.add_child(UiBackdrop.loss())
	_screen.screen_id = &"death"
	_screen.can_go_back = false
	_fill()
	root.add_child(_screen)


func _process(delta: float) -> void:
	if not _is_waking:
		return
	_shade.color.a -= delta / ProgressionSystem.tuning().number("death.fade_seconds")
	if _shade.color.a <= 0.0:
		queue_free()


func _fill() -> void:
	var is_over: bool = RunMode.current().is_one_life()
	var centre: CenterContainer = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.content.add_child(centre)
	var column: VBoxContainer = UiKit.column(20)
	column.custom_minimum_size.x = WIDTH
	centre.add_child(column)
	var ending: String = "over" if is_over else "again"
	column.add_child(UiKit.label("progression.death.title." + ending, UiKit.TITLE))
	if not is_over and DeathSystem.current(get_tree()).is_home_lost():
		ending = "home"
	elif not is_over and ProgressionSystem.tuning().number("death.weapon_wear") <= 0.0:
		ending = "mild"
	var key: StringName = StringName("progression.death.text." + ending)
	var text: Label = UiKit.plain_label(Localization.text(key, {"day": GameClock.day()}))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	var buttons: VBoxContainer = UiKit.column(4)
	column.add_child(buttons)
	if not is_over:
		_add(buttons, "progression.death.wake", _wake)
	if not is_over and _can_undo():
		_add(buttons, "progression.death.load", _load_last)
	_add(buttons, "progression.death.menu", UiRun.open_menu)


func _add(buttons: VBoxContainer, key: String, action: Callable) -> void:
	var button: Button = UiKit.button(key, action, UiKit.LIST_BUTTON)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	buttons.add_child(button)


## Leaving and continuing has always led back to the last save, so it is offered openly. Not in
## a mode that keeps every death.
func _can_undo() -> bool:
	var flow: FlowService = Services.other(&"flow") as FlowService
	return (
		not RunMode.current().keeps_death()
		and flow.autosave.is_running()
		and not (Services.save as SaveFiles).saves_of(flow.current_slot).is_empty()
	)


func _load_last() -> void:
	if not _is_waking:
		(Services.other(&"flow") as FlowService).load_newest()


## The world changes behind a black screen, which then clears.
func _wake() -> void:
	if _is_waking:
		return
	_screen.close()
	_shade.color.a = 1.0
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_waking = true
	DeathSystem.current(get_tree()).wake()
