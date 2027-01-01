class_name UiHudShell
extends UiLayer
## The display during play. Holds every entry of the `hud` slot. Registered as `scenes/hud`.
##
## An entry can name an `area` in its params. The areas stack what is in them, so that two
## features never write over each other. The others place themselves.

## Widgets that place themselves in a lower corner, which the text at the bottom stays clear of.
const CORNER: StringName = &"hud_corner"
const LAYER: int = 10
const MARGIN: float = 40.0
const GAP: int = 8
## Between two areas that stand above each other.
const APART: float = 24.0
## Clears the status tag, which is 116 high and 40 from the edge.
const BOTTOM: float = 172.0

## What is only for playing, and hidden behind a menu or a conversation.
var play: Control = _cover("Play")
## By the name that an entry gives as `area`: left, centre, right or bottom.
var areas: Dictionary[String, VBoxContainer] = {}

## What stays there. An entry asks for it with `in_menus`.
var _menus: Control = _cover("Menus")


func _ready() -> void:
	layer = LAYER
	# Notifications also come and go while a menu is open.
	process_mode = Node.PROCESS_MODE_ALWAYS
	super._ready()
	for cover: Control in [play, _menus]:
		cover.process_mode = Node.PROCESS_MODE_PAUSABLE
		root.add_child(cover)
	for id: String in ["left", "centre", "right", "bottom"]:
		var area: VBoxContainer = UiKit.column(GAP)
		area.name = id.to_pascal_case()
		area.mouse_filter = Control.MOUSE_FILTER_IGNORE
		areas[id] = area
	areas["bottom"].alignment = BoxContainer.ALIGNMENT_END
	for entry: ExtensionEntry in Extensions.entries(&"hud"):
		_add(entry)
	Events.app.flow_changed.connect(func(_from: StringName, _to: StringName) -> void: _show_play())
	_show_play()


func _process(_delta: float) -> void:
	_place()


func _add(entry: ExtensionEntry) -> void:
	var widget: Node = entry.create() as Node
	if widget == null:
		return
	widget.name = String(entry.id).to_pascal_case()
	var in_menus: bool = entry.params.get("in_menus", false)
	var host: Control = _menus if in_menus else play
	var area: VBoxContainer = areas.get(entry.params.get("area", ""))
	if area != null:
		# Drawn in the order of the first entry in it.
		if area.get_parent() == null:
			host.add_child(area)
		host = area
	var control: Control = widget as Control
	if area != null and control != null and control.size_flags_horizontal == Control.SIZE_FILL:
		control.size_flags_horizontal = _side_of(area)
	host.add_child(widget)
	UiFieldPrint.dress(widget, entry.id)


func _side_of(area: VBoxContainer) -> Control.SizeFlags:
	if area == areas["left"]:
		return Control.SIZE_SHRINK_BEGIN
	return Control.SIZE_SHRINK_END if area == areas["right"] else Control.SIZE_SHRINK_CENTER


## Below the screen's centre the areas have room, but at its top a bar in the middle can come
## near the corners on a narrow screen. Then the corners begin below it.
func _place() -> void:
	var edge: Rect2 = UiSafeArea.inside(root)
	var centre: Rect2 = _box(areas["centre"], edge)
	centre.position.x = edge.get_center().x - centre.size.x / 2.0
	var left: Rect2 = _box(areas["left"], edge)
	var right: Rect2 = _box(areas["right"], edge)
	right.position.x = edge.end.x - right.size.x
	if centre.size.y > 0.0:
		for corner: String in ["left", "right"]:
			var box: Rect2 = left if corner == "left" else right
			if box.grow(APART).intersects(centre):
				box.position.y = centre.end.y + APART
			if corner == "left":
				left = box
			else:
				right = box
	var bottom: Rect2 = _box(areas["bottom"], edge)
	bottom.position = Vector2(
		(root.size.x - bottom.size.x) / 2.0, edge.end.y + MARGIN - BOTTOM - bottom.size.y
	)
	bottom = UiSafeArea.clear_of_corners(bottom, root.size)
	bottom.position.y = _above_corners(bottom)
	for each: Array in [["centre", centre], ["left", left], ["right", right], ["bottom", bottom]]:
		var area: VBoxContainer = areas[each[0]]
		var place: Rect2 = each[1]
		area.position = place.position
		area.size = place.size


## Long lines at a large interface size reach the tag and the wounds in the lower left. Then
## they go above them.
func _above_corners(bottom: Rect2) -> float:
	var top: float = bottom.position.y
	for child: Node in play.get_children():
		var widget: Control = child as Control
		if widget == null or not widget.visible or widget.modulate.a == 0.0:
			continue
		var is_low: bool = widget.position.y > root.size.y / 2.0
		if is_low and widget.is_in_group(CORNER) and widget.get_rect().intersects(bottom):
			top = minf(top, widget.position.y - GAP - bottom.size.y)
	return top


func _box(area: VBoxContainer, edge: Rect2) -> Rect2:
	return Rect2(edge.position, area.get_combined_minimum_size())


func _show_play() -> void:
	play.visible = GameFlow.state not in [GameFlow.State.PAUSED, GameFlow.State.ENDING]


static func _cover(title: String) -> Control:
	var control: Control = Control.new()
	control.name = title
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	return control
