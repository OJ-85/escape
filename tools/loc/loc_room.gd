class_name LocRoom
extends RefCounted
## Finds texts that do not fit: cut off, outside the picture, outside their panel, or on top of
## each other. Looks at the layout and not at pixels, so it needs no display.

## Rounding, and letters that reach a little over their line.
const SLACK: float = 2.0

var problems: PackedStringArray = []

var _screen: Rect2 = Rect2()
## What can be seen of each text.
var _texts: Dictionary[Control, Rect2] = {}


static func check(root: Node, screen: Rect2) -> PackedStringArray:
	var room: LocRoom = LocRoom.new()
	room._screen = screen
	room._visit(root)
	room._find_overlaps()
	return room.problems


func _visit(node: Node) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is Label or node is Button or node is RichTextLabel:
		var control: Control = node as Control
		if (control.get("text") as String).strip_edges() != "" and _alpha(control) > 0.05:
			_look_at(control)
	for child: Node in node.get_children():
		_visit(child)


func _look_at(control: Control) -> void:
	var words: Rect2 = text_rect(control)
	var cut: String = _cut(control)
	if cut != "":
		_report(control, cut)
	var visible: Rect2 = _on_screen(control, words)
	var above: Node = control.get_parent()
	while above is Control:
		var around: Control = above as Control
		if around is ScrollContainer:
			# What is outside can be scrolled to, up and down.
			var frame: Rect2 = _on_screen(around, Rect2(Vector2.ZERO, around.size))
			if visible.position.x < frame.position.x - SLACK or visible.end.x > frame.end.x + SLACK:
				_report(control, "is wider than its list")
			if visible.end.y < frame.position.y or visible.position.y > frame.end.y:
				return
			visible = visible.intersection(frame)
		elif (
			around is PanelContainer or around is Panel or around is Button or around.clip_contents
		):
			var frame: Rect2 = _on_screen(around, Rect2(Vector2.ZERO, around.size))
			if not frame.grow(SLACK).encloses(visible):
				_report(control, "reaches out of its panel %s" % around.name)
				break
		above = above.get_parent()
	if not _screen.grow(SLACK).encloses(visible):
		_report(control, "reaches out of the picture")
	_texts[control] = visible


func _cut(control: Control) -> String:
	if control is Label:
		var label: Label = control as Label
		var hidden: int = label.get_line_count() - label.get_visible_line_count()
		if hidden > 0:
			return "hides %d of %d lines" % [hidden, label.get_line_count()]
		var trims: bool = label.clip_text or label.text_overrun_behavior != 0
		if trims and _natural_width(label) > label.size.x + SLACK:
			if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
				return "is cut off"
	elif control is Button:
		var button: Button = control as Button
		var trims: bool = button.clip_text or button.text_overrun_behavior != 0
		if trims and _natural_width(button) > text_rect(button).size.x + SLACK:
			return "is cut off"
	elif control is RichTextLabel:
		var rich: RichTextLabel = control as RichTextLabel
		if not rich.scroll_active and rich.get_content_height() > rich.size.y + SLACK:
			return "is cut off"
	return ""


## Where the letters are, in the control's own space.
static func text_rect(control: Control) -> Rect2:
	var label: Label = control as Label
	if label == null or label.get_line_count() == 0:
		return Rect2(Vector2.ZERO, control.size)
	var result: Rect2 = Rect2()
	var letters: int = label.get_total_character_count()
	for index: int in [0, letters - 1]:
		var bounds: Rect2 = label.get_character_bounds(index)
		if bounds.has_area():
			result = bounds if not result.has_area() else result.merge(bounds)
	if not result.has_area():
		return Rect2(Vector2.ZERO, control.size)
	if label.get_line_count() > 1:
		result.position.x = 0.0
		result.size.x = control.size.x
	return result


static func _natural_width(control: Control) -> float:
	var shown: String = control.atr(control.get("text") as String)
	var font: Font = control.get_theme_font(&"font")
	var letters: int = control.get_theme_font_size(&"font_size")
	return font.get_multiline_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x


func _find_overlaps() -> void:
	var controls: Array[Control] = _texts.keys()
	for first: int in controls.size():
		for second: int in range(first + 1, controls.size()):
			var a: Control = controls[first]
			var b: Control = controls[second]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var shared: Rect2 = _texts[a].intersection(_texts[b])
			if shared.size.x > SLACK and shared.size.y > SLACK * 3.0:
				_report(a, 'lies on "%s"' % b.atr(b.get("text") as String).left(40))


static func _alpha(item: CanvasItem) -> float:
	var alpha: float = item.modulate.a * item.self_modulate.a
	var above: Node = item.get_parent()
	while above is CanvasItem:
		alpha *= (above as CanvasItem).modulate.a
		above = above.get_parent()
	return alpha


static func _on_screen(control: Control, area: Rect2) -> Rect2:
	return control.get_global_transform_with_canvas() * area


func _report(control: Control, what: String) -> void:
	var shown: String = control.atr(control.get("text") as String).left(60).replace("\n", " / ")
	var place: String = "%s/%s" % [control.get_parent().name, control.name]
	problems.append('"%s" %s (%s)' % [shown, what, place])
