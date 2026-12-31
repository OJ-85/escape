class_name NpcWorkProps
extends Node2D
## Disposable drawings on the working hand. Keep held gameplay items untouched.

const ITEMS: Dictionary = {
	&"cook": [&"sprite.weapons.frying_pan", .72],
	&"hammer": [&"sprite.weapons.claw_hammer", .8],
	&"weld": [&"sprite.weapons.torch", .7],
	&"radio": [&"sprite.world.radio_set", .26],
	&"write": [&"sprite.world.papers", .34],
	&"work_bench": [&"sprite.world.papers", .38],
	&"push": [&"sprite.world.shopping_cart", .75],
	&"carry": [&"sprite.items.crate", .52],
}
var job: StringName
var _prop: Sprite2D


func show_task(task: StringName) -> void:
	var figure := get_parent() as ArtRig
	if job != task:
		if _prop != null:
			_prop.hide()
			_prop.queue_free()
			_prop = null
		job = task
		if ITEMS.has(job):
			_prop = Assets.sprite(ITEMS[job][0] as StringName)
			_prop.scale *= ITEMS[job][1] as float
			_prop.light_mask = (figure.socket(&"torso") as Sprite2D).light_mask
			add_child(_prop)
		queue_redraw()
	if job == &"weld":
		queue_redraw()
	if _prop == null and job not in [&"sweep", &"dig", &"fish", &"tend"]:
		return
	var hand := figure.socket(&"hand_r")
	global_transform = hand.global_transform
	if job in [&"write", &"work_bench", &"carry", &"push"]:
		global_position = hand.global_position.lerp(figure.socket(&"hand_l").global_position, .5)
		rotation = 0.
		if job == &"push":
			position.x += Units.m(.36)


func _draw() -> void:
	if job in [&"dig", &"sweep", &"fish"]:
		var tip := Vector2(Units.m(1.08 if job == &"fish" else .62), 0)
		draw_line(-tip * .24, tip, Color("4d3b2c"), 2.2)
		draw_line(-tip * .24, tip, Color("9a8162"), 1.)
		if job == &"fish":
			draw_line(tip, tip + Vector2(36., 6.), Color("b3ab95"), .6)
		elif job == &"dig":
			var blade := PackedVector2Array(
				[
					tip + Vector2(-1, -4),
					tip + Vector2(4, -4),
					tip + Vector2(7, 0),
					tip + Vector2(4, 4),
					tip + Vector2(-1, 4)
				]
			)
			draw_colored_polygon(blade, Color("73777a"))
			draw_line(blade[1], blade[2], Color("a9b0b2"))
		else:
			draw_rect(Rect2(tip - Vector2(1, 7), Vector2(3, 14)), Color("4d3b2c"))
			for i: int in range(-6, 7, 2):
				draw_line(tip + Vector2(2, i), tip + Vector2(6, i * 1.17), Color("8b7e53"), 1.7)
	elif job == &"weld":
		var point := Vector2(5., 0.)
		draw_circle(point, 1.3, Color("a9b0b2"))
		for i: int in 3:
			var ray := Vector2.RIGHT.rotated(-1.5 + i * 1.35)
			draw_line(point + ray * 2, point + ray * (3. + sin(rotation * 9. + i)), Color("c79a3e"))

	elif job == &"tend":
		draw_rect(Rect2(-4, -2, 8, 4), Color("d6cfba"))
