class_name UiStickScroll
extends Node
## Lets the right stick scroll a text beside a list. The focus stays in the list, so nothing
## else would bring a long text into view for a gamepad. Add it to the ScrollContainer.

const SPEED: float = 1100.0

var _part: float = 0.0


func _process(delta: float) -> void:
	var area: ScrollContainer = get_parent() as ScrollContainer
	if area == null or not area.is_visible_in_tree():
		return
	_part += Input.get_axis(&"aim_up", &"aim_down") * SPEED * delta
	var whole: int = int(_part)
	if whole != 0:
		_part -= whole
		area.scroll_vertical += whole
