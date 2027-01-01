extends Node2D
## At 60 Hz. Sample the engine, lamp, stove and four trap responses every three ticks.

var traps: Array[Node2D] = []
var keys: Array[String] = ["jaws", "spikes", "fire", "shock"]


func _unit(i: int, key: StringName) -> Node2D:
	var host := Node2D.new()
	host.position = Vector2(70, i * 116 + 60)
	host.scale = Vector2.ONE * 3.
	add_child(host)
	host.add_child(Assets.sprite(key))
	return host


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color("49463d"))
	var light := DirectionalLight2D.new()
	light.height = .74
	light.energy = .39
	add_child(light)
	var power := HideoutPower.new()
	power.add_fuel(14.)
	var machine := _unit(0, &"sprite.world.generator")
	var engine := HideoutIndicators.new(HideoutIndicators.Kind.ENGINE)
	machine.add_child(engine)
	var tube := HideoutIndicators.new(HideoutIndicators.Kind.TUBE)
	_unit(1, &"sprite.world.uv_lamp").add_child(tube)
	var flame := HideoutIndicators.new(HideoutIndicators.Kind.STOVE)
	_unit(2, &"sprite.crafting.stove").add_child(flame)
	for k: String in keys:
		traps.append(_unit(3 + traps.size(), StringName("sprite.hideout.trap_" + k)))
	var coil := HideoutIndicators.new(HideoutIndicators.Kind.COIL)
	traps[3].add_child(coil)
	var radio := preload("res://game/npc/npc_radio_set.tscn").instantiate() as NpcRadioSet
	radio.position = Vector2(70, 872)
	radio.scale = Vector2.ONE * 3.
	radio.is_on = false
	add_child(radio)
	var listener := Node2D.new()
	listener.position = radio.position
	listener.add_to_group(Groups.PLAYER)
	add_child(listener)
	var strip := Image.create_empty(140 * 17, 928, false, Image.FORMAT_RGB8)
	for n: int in 49:
		if n == 3:
			power.switch(true)
			radio.is_on = true
		if n == 15:
			for i: int in 4:
				if i < 3:
					var sprite := traps[i].get_child(0) as Sprite2D
					sprite.texture = Assets.texture(
						StringName("sprite.hideout.trap_" + keys[i] + "_spent")
					)
				HideoutTrapLook.refresh(
					traps[i], StringName("fitting.trap_" + keys[i]), i < 3, true
				)
			coil.arc = .24
		if n == 25:
			power.fuel_l = 1.
		if n == 38:
			power.switch(false)
		engine.engine(1. / 60., power, machine.get_child(0) as Sprite2D)
		tube.feed(1. / 60., power.is_powered())
		flame.feed(1. / 60., n >= 7 and n < 42)
		coil.feed(1. / 60., power.is_powered() and n < 15)
		await RenderingServer.frame_post_draw
		if n % 3 == 0:
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			strip.blit_rect(shot, Rect2i(0, 0, 140, 928), Vector2i(roundi(n * 140 / 3.), 0))
		await get_tree().process_frame
	strip.save_png("res://build/heat.png")
	get_tree().quit()
