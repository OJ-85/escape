class_name GroundShade
extends Node2D
## Contact at the base of street props and the moving panels of interactive objects.
## The source sprite owns the shade, so breaking, hiding or turning it does the same below.

const FLAT: Array[String] = [
	"puddle", "blood", "oil_stain", "rug", "leaves", "papers", "scorch", "stain", "hopscotch"
]

var _soft := Assets.texture(&"sprite.fx.shadow_body")


static func watch(chunk: MapChunk) -> void:
	var index := 0
	for node: Node in chunk.get_children():
		if node is MapThing:
			track((node as MapThing).visual)
		elif node is DenThing:
			track(node)
		elif node is Sprite2D and (node as Sprite2D).z_index == MapChunk.PROP_Z:
			if index >= chunk.part.prop_assets.size():
				continue
			var id := chunk.part.prop_assets[index]
			index += 1
			var prop := node as Sprite2D
			if id == "sprite.world.ambulance":
				RescueLights.fit(prop, chunk.part.level)
			if casts(id):
				_piece(prop)


static func fitting(node: Node) -> void:
	if node is HideoutFitting:
		track(node.get_node(^"Visual"))


static func track(visual: Node) -> void:
	if not visual.child_entered_tree.is_connected(_piece):
		visual.child_entered_tree.connect(_piece)
	for panel: Node in visual.get_children():
		_piece(panel)


static func casts(id: String) -> bool:
	if id.begins_with("sprite.fx."):
		return false
	var kind := id.get_slice(".", 2)
	for mark: String in FLAT:
		if kind.begins_with(mark):
			return false
	return true


static func _piece(node: Node) -> void:
	var sprite := node as Sprite2D
	if sprite == null or sprite.has_node(^"GroundShade"):
		return
	var shade := GroundShade.new()
	shade.name = "GroundShade"
	shade.show_behind_parent = true
	shade.light_mask = sprite.light_mask
	sprite.add_child(shade)
	sprite.item_rect_changed.connect(shade.queue_redraw)


func _draw() -> void:
	var sprite := get_parent() as Sprite2D
	if sprite.texture == null:
		return
	var box := sprite.get_rect()
	# Short, close umbra that follows the alpha cutout, then a soft edge under it.
	var lift := minf(6., box.size[box.size.min_axis_index()] * .065)
	var footprint := box.grow(lift)
	footprint.position.y += lift
	var source := (
		sprite.region_rect
		if sprite.region_enabled
		else Rect2(Vector2.ZERO, sprite.texture.get_size())
	)
	draw_texture_rect_region(sprite.texture, footprint, source, Color(0, 0, 0, .24))
	draw_texture_rect(_soft, box.grow(lift * 3.), false, Color(1, 1, 1, .42))
