class_name LockpickView
extends PanelContainer
## Shows the lock while it is picked: the pins, the zone of the next one and the pointer. In the
## `hud` slot. Input is up to LockpickSystem.

const WIDTH: float = 420.0
const TRACK_HEIGHT: float = 26.0
const PIN_SIZE: Vector2 = Vector2(28.0, 10.0)
const POINTER: float = 6.0
const GAP: int = 14
## Below the middle, so that the door stays in view.
const DOWN: float = 0.68

var _track: Control = Control.new()
var _prompt: UiPrompt = null
var _steady: Label = UiKit.label("loot.lock.steady", UiKit.CAPTION)


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var column: VBoxContainer = UiKit.column(GAP)
	add_child(column)
	column.add_child(UiKit.label("loot.lock.title", UiKit.SECTION))
	_track.custom_minimum_size = Vector2(WIDTH, TRACK_HEIGHT + GAP + PIN_SIZE.y)
	_track.draw.connect(_draw_track)
	column.add_child(_track)
	_prompt = UiPrompt.create(&"interact", &"loot.lock.set")
	column.add_child(_prompt)
	column.add_child(_steady)


func _process(_delta: float) -> void:
	var system: LockpickSystem = LockpickSystem.current(get_tree())
	visible = system != null and system.is_picking()
	if not visible:
		return
	_prompt.visible = system.is_timed()
	_steady.visible = not system.is_timed()
	reset_size()
	var host: Vector2 = get_parent_control().size
	position = Vector2((host.x - size.x) / 2.0, host.y * DOWN - size.y / 2.0).round()
	_track.queue_redraw()


func _draw_track() -> void:
	var system: LockpickSystem = LockpickSystem.current(get_tree())
	if system == null or not system.is_picking():
		return
	var attempt: LockAttempt = system.attempt
	for pin: int in attempt.pins:
		var at: Vector2 = Vector2(pin * (PIN_SIZE.x + GAP), 0.0)
		var is_set: bool = pin < attempt.pins_set
		_track.draw_rect(Rect2(at, PIN_SIZE), _colour(&"accent" if is_set else &"line"))
	if not system.is_timed():
		return
	var top: float = PIN_SIZE.y + GAP
	_track.draw_rect(Rect2(0.0, top, WIDTH, TRACK_HEIGHT), _colour(&"line"))
	var zone: Vector2 = attempt.zone() * WIDTH
	_track.draw_rect(Rect2(zone.x, top, zone.y - zone.x, TRACK_HEIGHT), _colour(&"accent"))
	var x: float = attempt.pointer() * (WIDTH - POINTER)
	_track.draw_rect(Rect2(x, top - 4.0, POINTER, TRACK_HEIGHT + 8.0), _colour(&"text"))


func _colour(id: StringName) -> Color:
	return get_theme_color(id, &"Palette")
