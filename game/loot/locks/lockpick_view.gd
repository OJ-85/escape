class_name LockpickView
extends PanelContainer
## Shows the lock while it is picked: the pins, the zone of the next one and the pointer. In the
## `hud` slot. Input is up to LockpickSystem.

const WIDTH: float = 420.0
const TRACK_HEIGHT: float = 26.0
const BARREL := 104.0
const POINTER: float = 6.0
const GAP: int = 14
## Below the middle, so that the door stays in view.
const DOWN: float = 0.68

var _lock: Texture2D
var _track: Control = Control.new()
var _prompt: UiPrompt = null
var _steady: Label = UiKit.label("loot.lock.steady", UiKit.CAPTION)


func _ready() -> void:
	_lock = Assets.texture(&"sprite.plates.lock")
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var column: VBoxContainer = UiKit.column(GAP)
	add_child(column)
	column.add_child(UiKit.label("loot.lock.title", UiKit.SECTION))
	_track.custom_minimum_size = Vector2(WIDTH, TRACK_HEIGHT + GAP + BARREL)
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
	_track.draw_rect(Rect2(82, 17, 300, 71), Color("100f0e"))
	var step := 276. / attempt.pins
	for pin: int in attempt.pins:
		var pin_x := 96 + step * (pin + .5)
		var lift := pin_lift(attempt, pin, system.is_timed() and not UiMotion.quiet())
		_pin(pin_x, lift, pin < attempt.pins_set)
	_track.draw_texture_rect(_lock, Rect2(0, 0, WIDTH, BARREL), false)
	if not system.is_timed():
		return
	var top: float = BARREL + GAP
	_track.draw_rect(Rect2(0.0, top, WIDTH, TRACK_HEIGHT), _colour(&"line"))
	var zone: Vector2 = attempt.zone() * WIDTH
	_track.draw_rect(Rect2(zone.x, top, zone.y - zone.x, TRACK_HEIGHT), _colour(&"accent"))
	var x: float = attempt.pointer() * (WIDTH - POINTER)
	_track.draw_rect(Rect2(x, top - 4.0, POINTER, TRACK_HEIGHT + 8.0), _colour(&"text"))


func _colour(id: StringName) -> Color:
	return get_theme_color(id, &"Palette")


## The next pin rides the pick as it crosses the zone. Only caught pins
## stay above the shear line. The pointer below still gives exact timing.
static func pin_lift(attempt: LockAttempt, pin: int, move: bool) -> float:
	if pin < attempt.pins_set:
		return 1.
	if pin > attempt.pins_set or not move:
		return 0.
	var zone := attempt.zone()
	var centre := (zone.x + zone.y) * .5
	return .76 * (1. - smoothstep(0., zone.y - zone.x, absf(attempt.pointer() - centre)))


func _pin(x: float, lift: float, caught: bool) -> void:
	var head := 53. - lift * 21.
	var spring := PackedVector2Array()
	for i: int in 9:
		spring.append(Vector2(x + (-7 if i % 2 else 7), lerpf(18., head, i / 8.)))
	_track.draw_polyline(spring, Color("968674"), 2., true)
	var brass := _colour(&"accent") if caught else Color("968165")
	_track.draw_rect(Rect2(x - 16, head, 32, 31), brass.darkened(.5))
	_track.draw_rect(Rect2(x - 13, head, 22, 29), brass)
	_track.draw_rect(Rect2(x - 9, head, 4, 29), brass.lightened(.55))
	_track.draw_line(Vector2(x - 16, head + 5), Vector2(x + 16, head + 5), Color("42311e"), 2)
	if caught:
		_track.draw_polyline(
			[Vector2(x - 9, 69), Vector2(x - 2, 76), Vector2(x + 10, 63)],
			_colour(&"accent"),
			3.,
			true
		)
