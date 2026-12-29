class_name CraftingScreen
extends UiPageScreen
## Work at one station. A workbench also shows every page of the `workbench_panels` slot.

const DIM: float = 0.93

var station: CraftingStation = null
var page: CraftingPage = null
var tabs: UiTabs = null


static func create(of_station: CraftingStation) -> CraftingScreen:
	var screen: CraftingScreen = CraftingScreen.new()
	screen.station = of_station
	screen.title_key = CraftingBench.TITLES.get(of_station.kind, &"crafting.hand.title")
	return screen


func _init() -> void:
	super()
	screen_id = &"crafting"
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.022, 0.025, DIM)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	move_child(dim, 0)


func _unhandled_input(event: InputEvent) -> void:
	if is_active() and event.is_action_pressed(&"craft"):
		get_viewport().set_input_as_handled()
		_back()
		return
	super(event)


func _body() -> Control:
	page = CraftingPage.new()
	page.station = station
	tabs = UiTabs.new()
	tabs.add_page(&"crafting.page", page)
	if station.kind == CraftingStation.WORKBENCH:
		for entry: ExtensionEntry in Extensions.entries(&"workbench_panels"):
			var panel: Control = entry.create() as Control
			if panel != null:
				tabs.add_page(StringName(entry.params.get("title_key", "") as String), panel)
	return tabs
