class_name WorldMapView
extends Control
## The map as a window that can be moved and zoomed, with names, notes and the player on it.

## The player wants to write at a cell of the region, or change what stands there.
signal chosen(cell: Vector2)

const TYPE: StringName = WorldMapSheet.TYPE
const LOOK: Theme = preload("res://game/worldmap/world_map_theme.tres")
const STAMP_RADIUS: float = 13.0

## In cells, and in pixels per cell.
var centre: Vector2 = Vector2.ZERO
var zoom: float = 1.0
## Marks the cell that is being written on. Shown while `is_writing`.
var target: Vector2 = Vector2.ZERO
var is_writing: bool = false:
	set(value):
		is_writing = value
		_marks.queue_redraw()
## False for a picture that cannot be used, as on the pause menu.
var is_usable: bool = true

var _plan: RegionPlan = null
var _record: WorldMapRecord = null
var _player_cell: Vector2 = -Vector2.ONE
var _sheet: WorldMapSheet = null
var _goals: Array[WorldMapGoals.Goal] = []
var _homes: Array[Vector2] = []
var _dens: Dictionary[StringName, bool] = {}
var _was_moved: bool = false
var _marks: Control = Control.new()
var _tuning: TuningTable = Content.tuning(&"worldmap")
var _pressed_at: Vector2 = Vector2.INF
var _is_dragging: bool = false
## The keys have moved the map, so its middle is the spot that is meant. With a mouse it is
## the pointer.
var _fresh: Dictionary = {}
var _stroke := 1.
var _is_steered: bool = false


static func create(plan: RegionPlan, record: WorldMapRecord, player_cell: Vector2) -> WorldMapView:
	var view: WorldMapView = WorldMapView.new()
	view._plan = plan
	view._record = record
	view._player_cell = player_cell
	view.centre = player_cell
	view.zoom = view._tuning.number("view.zoom_start")
	view._sheet = WorldMapSheet.new(plan, record, LOOK)
	view.add_child(view._sheet)
	view.add_child(view._marks)
	return view


func _init() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)


func _ready() -> void:
	resized.connect(_on_resized)
	_record.changed.connect(_on_record_changed)
	_record.written.connect(_write_note)
	UiService.current().input_changed.connect(_marks.queue_redraw)
	if not is_usable:
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	_homes = WorldMapGoals.homes(HideoutSystem.current(get_tree()), _plan)
	_goals = WorldMapGoals.of(QuestLog.current(get_tree()), _plan, _homes)
	_dens = WorldMapGoals.dens(DenSystem.current(get_tree()), _plan)
	_place()


func _write_note(note: Dictionary) -> void:
	_fresh = note
	_stroke = 1. if UiMotion.quiet() else 0.


func _process(delta: float) -> void:
	if _stroke < 1.:
		_stroke = 1. if UiMotion.quiet() else minf(_stroke + delta / .26, 1.)
		_marks.queue_redraw()
	if not is_usable or not has_focus():
		return
	var push: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	push += Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	if push != Vector2.ZERO:
		_is_steered = true
		var speed: float = _tuning.number("view.pan_pixels_per_second") / zoom
		move_to(centre + push.limit_length() * speed * delta)


func to_view(cell: Vector2) -> Vector2:
	return (cell - centre) * zoom + size / 2.0


func to_cell(at: Vector2) -> Vector2:
	return (at - size / 2.0) / zoom + centre


func move_to(cell: Vector2) -> void:
	centre = cell
	_was_moved = true
	_place()


## Zooms by a number of steps, and keeps a point of the view where it is.
func zoom_by(steps: float, around: Vector2 = size / 2.0) -> void:
	var held: Vector2 = to_cell(around)
	zoom *= pow(_tuning.number("view.zoom_step"), steps)
	_limit_zoom()
	centre = held - (around - size / 2.0) / zoom
	_was_moved = true
	_place()


## How near a note must be to a cell to be the one that is meant.
func reach() -> float:
	return _tuning.number("notes.reach_pixels") / zoom


func _limit_zoom() -> void:
	var sheet: Vector2 = Vector2(_plan.def.size_cells())
	var whole: float = minf(size.x / sheet.x, size.y / sheet.y)
	var most: float = _tuning.number("view.zoom_max")
	zoom = clampf(zoom, minf(whole, most), most)


func _is_aimed_by_middle() -> bool:
	return is_usable and (_is_steered or UiService.current().is_gamepad())


## While a screen opens, the view passes through sizes that push the player out of the middle.
func _on_resized() -> void:
	if not _was_moved:
		centre = _player_cell
	_place()


## Keeps the sheet in the view, or in its middle where it is smaller than the view.
func _place() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_limit_zoom()
	var sheet: Vector2 = Vector2(_plan.def.size_cells())
	var half: Vector2 = (size / zoom / 2.0).min(sheet / 2.0)
	# Whoever aims with the middle of the view must be able to move it over every spot.
	var rim: Vector2 = half.min(Vector2.ONE * RegionDef.MARGIN) if _is_aimed_by_middle() else half
	centre = centre.clamp(rim, sheet - rim)
	_sheet.scale = Vector2.ONE * zoom
	_sheet.position = to_view(Vector2.ZERO)
	_marks.queue_redraw()


func _on_record_changed() -> void:
	_sheet.refresh()
	_marks.queue_redraw()


# --- Input


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_use_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		if _is_steered:
			_is_steered = false
			_marks.queue_redraw()
		if _pressed_at != Vector2.INF:
			_drag(event as InputEventMouseMotion)
	elif event.is_action_pressed(&"ui_accept"):
		accept_event()
		chosen.emit(centre)
	else:
		# The view uses the directions itself, so they must not move the focus.
		for action: StringName in [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]:
			if event.is_action(action):
				accept_event()


func _use_button(event: InputEventMouseButton) -> void:
	if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom_by(1.0, event.position)
	elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom_by(-1.0, event.position)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed_at = event.position
			_is_dragging = false
			return
		var is_click: bool = _pressed_at != Vector2.INF and not _is_dragging
		_pressed_at = Vector2.INF
		if is_click:
			chosen.emit(to_cell(event.position))


func _drag(event: InputEventMouseMotion) -> void:
	if not _is_dragging:
		var way: float = event.position.distance_to(_pressed_at)
		_is_dragging = way > _tuning.number("view.drag_pixels")
	if _is_dragging:
		move_to(centre - event.relative / zoom)


# --- Names, notes and the player, which keep their size at every zoom


func _colour(id: StringName) -> Color:
	return LOOK.get_color(id, TYPE)


func _draw_marks() -> void:
	for road: Dictionary in WorldMapSheet.roads(_plan):
		var middle: Vector2 = Rect2(road["area"] as Rect2i).get_center()
		if road["piece"] in _plan.closed and _record.is_explored(middle):
			_draw_cross(to_view(middle), 10.0, _colour(&"ink"), 3.0)
	# Below the names, which have to stay legible.
	for goal: WorldMapGoals.Goal in _goals:
		_draw_circle(goal.area, 4.0 if goal.is_followed else 2.0, goal.is_followed)
	for place: RegionPlace in _plan.places:
		_draw_name(place)
	for crossing: Dictionary in _plan.def.crossings:
		_draw_crossing(crossing)
	_draw_known()
	for note: Dictionary in _record.notes:
		var at: Vector2 = to_view(note["cell"] as Vector2)
		# The label and stamp are readable immediately. The pencil
		# circles the new mark without delaying input.
		if is_same(note, _fresh) and _stroke < 1.:
			_marks.draw_arc(
				at,
				21.,
				-2.,
				-2. + TAU * _stroke,
				28,
				Color(_colour(&"pencil"), 1. - smoothstep(.72, 1., _stroke)),
				2.5,
				true
			)
		draw_stamp(_marks, note["stamp"] as StringName, at, STAMP_RADIUS, _colour(&"pencil"))
		var text_at: Vector2 = at + Vector2(STAMP_RADIUS + 7.0, 9.0)
		_write(note["text"] as String, text_at, &"hand", _colour(&"pencil"), false)
	_draw_player()
	if is_writing:
		_draw_target(to_view(target))
	elif _is_aimed_by_middle():
		_draw_target(size / 2.0)


## Landmarks are printed on the map. The player writes in the other places after a visit, or in
## pencil when somebody has sent them there.
func _draw_name(place: RegionPlace) -> void:
	var is_printed: bool = place.kind == RegionPlace.LANDMARK
	var is_visited: bool = _record.visited.has(place.location_id)
	var is_goal: bool = _goals.any(
		func(goal: WorldMapGoals.Goal) -> bool: return goal.location_id == place.location_id
	)
	if not is_printed and not is_visited and not is_goal:
		return
	var area: Rect2 = Rect2(place.area())
	var at: Vector2 = to_view(Vector2(area.get_center().x, area.position.y)) - Vector2(0, 8)
	var text: String = tr(place.info().name_key)
	if is_printed:
		var symbol := at - Vector2(_width(text.to_upper(), &"print") * .5 + 16, 9)
		_place_stamp(place.location_id, symbol)
		_write(text.to_upper(), at, &"print", _colour(&"print"), true)
	if _record.visited.has(place.location_id):
		if is_printed:
			var half: float = _width(text.to_upper(), &"print") / 2.0
			_marks.draw_line(
				at + Vector2(-half, 5), at + Vector2(half, 3), _colour(&"ink"), 2.0, true
			)
		else:
			_write(text, at, &"hand", _colour(&"ink"), true)
	elif not is_printed:
		_write(text, at, &"hand", _colour(&"pencil"), true)


## Signs for the player's homes and the dens.
func _draw_known() -> void:
	var pencil: Color = _colour(&"pencil")
	for cell: Vector2 in _homes:
		draw_stamp(_marks, &"safe", to_view(cell), STAMP_RADIUS, _colour(&"ink"))
		_write(tr(&"worldmap.home"), to_view(cell) + Vector2(0, 40), &"hand", _colour(&"ink"), true)
	for location_id: StringName in _dens:
		var area: Rect2 = Rect2(_plan.place(location_id).area())
		var at: Vector2 = to_view(area.get_center())
		draw_stamp(_marks, &"danger", at, STAMP_RADIUS, pencil)
		_write(tr(&"worldmap.den"), at + Vector2(0, 40), &"hand", pencil, true)
		if _dens[location_id]:
			_draw_cross(at, STAMP_RADIUS * 1.5, _colour(&"ink"), 3.0)


## An oval drawn in one go, whose ends miss each other. A second round marks the followed quest.
func _draw_circle(area: Rect2, line: float, is_double: bool) -> void:
	var middle: Vector2 = to_view(area.get_center())
	var reach_px: Vector2 = (area.size * zoom / 2.0 * 1.25).max(Vector2.ONE * 34.0)
	var points: PackedVector2Array = []
	var rounds: float = 2.0 if is_double else 1.0
	for step: int in int(48 * rounds) + 5:
		var turn: float = step / 48.0
		var wobble: float = 1.0 + 0.035 * sin(turn * TAU * 1.5 + 0.6) + 0.03 * turn
		points.append(middle + Vector2.from_angle(turn * TAU - 2.2) * reach_px * wobble)
	_marks.draw_polyline(points, Color(_colour(&"pencil"), 0.85), line, true)


func _draw_crossing(crossing: Dictionary) -> void:
	var id: StringName = StringName(crossing["id"] as String)
	var cell: Vector2 = Vector2(_plan.crossing_cell(id)) + Vector2.ONE * 0.5
	var sides: Dictionary[String, Vector2] = {
		"north": Vector2.UP, "south": Vector2.DOWN, "west": Vector2.LEFT, "east": Vector2.RIGHT
	}
	var way: Vector2 = sides[crossing["side"] as String]
	var tip: Vector2 = to_view(cell) + way * 26.0
	var wing: Vector2 = way.orthogonal() * 12.0
	var ink: Color = _colour(&"print")
	_marks.draw_line(to_view(cell) - way * 8.0, tip - way * 10.0, ink, 6.0, true)
	_marks.draw_colored_polygon([tip, tip - way * 16.0 + wing, tip - way * 16.0 - wing], ink)
	var to: StringName = StringName(crossing["to"] as String)
	var lines: PackedStringArray = []
	if RegionDef.exists(to):
		lines.append(tr(RegionDef.find(to).name_key).to_upper())
	if _record.is_explored(cell) and not RegionService.current().is_open(id):
		lines.append(tr(&"worldmap.closed"))
	for index: int in lines.size():
		var at: Vector2 = to_view(cell) + Vector2(0.0, 36.0 + index * 26.0)
		var is_name: bool = index == 0 and lines[0] != tr(&"worldmap.closed")
		var font: StringName = &"print" if is_name else &"hand"
		_write(lines[index], at, font, ink if is_name else _colour(&"pencil"), true)


func _draw_player() -> void:
	var at: Vector2 = to_view(_player_cell)
	var pencil: Color = _colour(&"pencil")
	_marks.draw_circle(at, 6.0, pencil, true, -1.0, true)
	_marks.draw_arc(at, 17.0, 0.35, TAU + 0.1, 40, pencil, 3.0, true)
	_write(tr(&"worldmap.you"), at + Vector2(0, 42), &"hand", pencil, true)


func _draw_target(at: Vector2) -> void:
	var ink: Color = _colour(&"ink")
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_marks.draw_line(at + way * 9.0, at + way * 24.0, ink, 3.0, true)


func _draw_cross(at: Vector2, reach_px: float, ink: Color, line: float) -> void:
	var leg: Vector2 = Vector2.ONE * reach_px
	_marks.draw_line(at - leg, at + leg, ink, line, true)
	leg.x = -leg.x
	_marks.draw_line(at - leg, at + leg, ink, line, true)


func _width(text: String, font: StringName) -> float:
	var letters: int = LOOK.get_font_size(font, TYPE)
	return LOOK.get_font(font, TYPE).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x


## With a rim in the colour of the paper, so that lines below do not spoil the letters.
func _write(text: String, at: Vector2, font: StringName, ink: Color, is_centred: bool) -> void:
	if text == "":
		return
	var letters: int = LOOK.get_font_size(font, TYPE)
	var from: Vector2 = at - Vector2(_width(text, font) / 2.0 if is_centred else 0.0, 0.0)
	var face: Font = LOOK.get_font(font, TYPE)
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	var rim: Color = Color(_colour(&"paper"), 0.75)
	_marks.draw_string_outline(face, from, text, left, -1, letters, 8, rim)
	_marks.draw_string(face, from, text, left, -1, letters, ink)


## Draws the mark of a note onto any canvas item, so that buttons can show it as well.
static func draw_stamp(
	canvas: CanvasItem, stamp: StringName, at: Vector2, radius: float, ink: Color
) -> void:
	var line: float = maxf(radius * 0.24, 2.0)
	match stamp:
		&"danger":
			var top: Vector2 = at + Vector2(0, -radius)
			var right: Vector2 = at + Vector2(radius, radius * 0.8)
			var left: Vector2 = at + Vector2(-radius, radius * 0.8)
			canvas.draw_polyline([top, right, left, top, right], ink, line, true)
			canvas.draw_line(
				at + Vector2(0, -radius * 0.3), at + Vector2(0, radius * 0.2), ink, line
			)
			canvas.draw_circle(at + Vector2(0, radius * 0.5), line * 0.6, ink)
		&"loot":
			var box: Rect2 = Rect2(at - Vector2(radius, radius * 0.6), Vector2(2.0, 1.5) * radius)
			canvas.draw_rect(box, ink, false, line)
			var lid: Vector2 = Vector2(box.position.x, at.y)
			canvas.draw_line(lid, lid + Vector2(box.size.x, 0), ink, line)
			canvas.draw_circle(at + Vector2(0, radius * 0.15), line, ink)
		&"locked":
			var box: Rect2 = Rect2(at - Vector2(radius * 0.8, 0), Vector2(1.6, 1.0) * radius)
			canvas.draw_rect(box, ink)
			canvas.draw_arc(at, radius * 0.55, PI, TAU, 16, ink, line, true)
		&"safe":
			var points: PackedVector2Array = [
				Vector2(-1.0, 0.0),
				Vector2(0.0, -0.95),
				Vector2(1.0, 0.0),
				Vector2(0.7, 0.0),
				Vector2(0.7, 0.9),
				Vector2(-0.7, 0.9),
				Vector2(-0.7, 0.0),
				Vector2(-1.0, 0.0),
			]
			for index: int in points.size():
				points[index] = at + points[index] * radius
			canvas.draw_polyline(points, ink, line, true)
		_:
			var bow: Vector2 = at + Vector2(0, -radius * 0.45)
			canvas.draw_arc(bow, radius * 0.5, -PI, PI * 0.5, 20, ink, line, true)
			var stem: Vector2 = bow + Vector2(0, radius * 0.5)
			canvas.draw_line(stem, stem + Vector2(0, radius * 0.4), ink, line, true)
			canvas.draw_circle(at + Vector2(0, radius * 0.85), line * 0.7, ink)


## Only printed names get a roadside sign. Never mark a hidden place.
func _place_stamp(id: StringName, at: Vector2) -> void:
	var ink := _colour(&"ink")
	var location := String(id)
	_marks.draw_circle(at, 12, _colour(&"paper"))
	if "clinic" in location or "hospital" in location:
		_marks.draw_rect(Rect2(at - Vector2(3, 10), Vector2(6, 20)), ink)
		_marks.draw_rect(Rect2(at - Vector2(10, 3), Vector2(20, 6)), ink)
	elif "station" in location or "depot" in location:
		for side: int in [-1, 1]:
			_marks.draw_line(at + Vector2(4 * side, -10), at + Vector2(7 * side, 10), ink, 2, true)
		for y: int in [-6, 0, 6]:
			_marks.draw_line(at + Vector2(-9, y), at + Vector2(9, y), ink, 2, true)
	else:
		_marks.draw_line(at + Vector2(-5, 11), at + Vector2(-5, -10), ink, 2, true)
		_marks.draw_colored_polygon(
			[at + Vector2(-5, -10), at + Vector2(10, -6), at + Vector2(-5, 0)], ink
		)
