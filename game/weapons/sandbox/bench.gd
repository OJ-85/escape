extends "res://game/weapons/sandbox/range.gd"
## The weapon page of the workbench on its own, with worn weapons and things to mend them.


class BenchScreen:
	extends UiPageScreen

	func _init() -> void:
		super()
		title_key = &"weapons.bench.title"

	func _body() -> Control:
		return Extensions.pick(&"workbench_panels", &"weapons").create() as Control


func _ready() -> void:
	super()
	var inventory: InventoryComponent = InventoryComponent.of(player)
	inventory.backpack.clear()
	for command: String in [
		# A gallery shown before this one may have left the gamepad's prompts on.
		"glyphs keyboard",
		"wear 35",
		"mod uv_strip",
		"give baseball_bat",
		"give scrap 5",
		"give tape 1",
		"give wood 4",
		"give shock_coil",
		"give burn_wrap"
	]:
		Debug.execute(command)
	var layer: UiLayer = UiLayer.new()
	add_child(layer)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.05, 0.055, 0.06)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.root.add_child(backdrop)
	layer.root.add_child(BenchScreen.new())
