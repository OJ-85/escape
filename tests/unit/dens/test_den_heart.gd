extends GutTest
## The heart is alive until it is cut, and it lies among its own roots.

const HEART: PackedScene = preload("res://game/dens/den_heart.tscn")


func _heart() -> DenGrowth:
	var heart: DenGrowth = HEART.instantiate() as DenGrowth
	(heart.get_node("Saveable") as Saveable).save_id = "test.heart"
	add_child_autofree(heart)
	return heart


## The biggest scale the body of the heart reaches in the seconds from `from` to `to` of a beat.
func _swell(heart: DenGrowth, body: Sprite2D, from: float, to: float) -> float:
	var most: float = 0.0
	heart._beat = from
	while heart._beat < to:
		heart._process(0.01)
		most = maxf(most, body.scale.y)
	return most


func _pictures(heart: DenGrowth) -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	for child: Node in heart.get_children():
		if child is Sprite2D and not child.is_queued_for_deletion():
			found.append(child as Sprite2D)
	return found


func test_it_beats_twice_and_the_roots_hold_still() -> void:
	var heart: DenGrowth = _heart()
	var pictures: Array[Sprite2D] = _pictures(heart)
	assert_eq(pictures.size(), 2, "the roots, and the heart on top of them")
	var roots: Sprite2D = pictures[0]
	var body: Sprite2D = pictures[1]
	assert_gt(roots.texture.get_width(), body.texture.get_width())
	var still: Vector2 = roots.scale
	var first: float = _swell(heart, body, 0.0, 0.1)
	var pause: float = _swell(heart, body, 0.22, DenGrowth.SECOND_BEAT)
	var second: float = _swell(heart, body, DenGrowth.SECOND_BEAT, 0.35)
	assert_gt(first, second)
	assert_gt(second, pause)
	assert_eq(roots.scale, still)


func test_a_cut_heart_lies_still() -> void:
	var heart: DenGrowth = _heart()
	heart.load_state({"cut": true})
	var body: Sprite2D = _pictures(heart).back()
	assert_same(body.texture, Assets.texture(&"sprite.dens.heart_cut"))
	var before: Vector2 = body.scale
	heart._process(0.1)
	assert_eq(body.scale, before)
