class_name DemoMenu
extends UiMainMenu
## The main menu with a line that says that this is the demo.


func _ready() -> void:
	super()
	var badge: Label = UiKit.label("demo.badge", UiKit.HEADING)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.offset_right = -UiMainMenuScreen.SIDE_MARGIN
	badge.offset_top = UiMainMenuScreen.EDGE_MARGIN
	root.add_child(badge)
