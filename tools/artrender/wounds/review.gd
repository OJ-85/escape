extends Node2D
var rigs: Array[ArtRig] = []


func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color("4a4b41"))
	for n: int in 30:
		var actor := Node2D.new()
		actor.position = Vector2(110 + n % 10 * 155, 100 + floori(n / 10.) * 210)
		actor.scale = Vector2.ONE * 3.1
		add_child(actor)
		var rig := ArtRig.new()
		rig.rig_id = [&"rig.husk", &"rig.sprinter", &"rig.crawler", &"rig.shrieker", &"rig.human"][
			0 if n < 10 else floori((n % 10) / 2.)
		]
		actor.add_child(rig)
		rigs.append(rig)
		if n < 10:
			rig.become("kill.25")
		var body := CombatBody.new()
		var marks := CombatMarks.attach(actor)
		var info := DamageInfo.create(30., DamageInfo.PIERCE)
		info.direction = Vector2.LEFT if n < 10 else Vector2.RIGHT.rotated(n % 2)
		info.limb = [&"head", &"arms", &"legs", &"torso"][n % 4]
		if n >= 20:
			info.limb = &"arms" if n % 2 == 0 else &"legs"
			body._limb_damage[info.limb] = 60.
			if info.limb == &"legs" and rig.has_animation(&"crawl"):
				rig.set_only_gait(&"crawl")
		marks.update_harm(body, info)
		body.free()
	await get_tree().create_timer(.6).timeout
	await save("hurt")
	for n: int in 20:
		var info := DamageInfo.create(30., DamageInfo.PIERCE)
		info.direction = Vector2.LEFT if n < 10 else Vector2.RIGHT.rotated(n % 2)
		if n >= 10 and n % 2:
			info.knockback = 1.
		CombatFall.start(rigs[n], info)
	await get_tree().create_timer(.35).timeout
	await save("mid")
	await get_tree().create_timer(.8).timeout
	await save("flat")
	var portraits := find_children("*", "CombatRemains", true, false)
	if portraits.size() != 20:
		push_error("Expected twenty flat bodies")
		get_tree().quit(1)
		return
	for portrait: CombatRemains in portraits:
		var surface := portrait.get_child(0) as SubViewport
		if (
			not portrait.visible
			or surface.get_child_count() != 0
			or surface.render_target_update_mode != SubViewport.UPDATE_DISABLED
		):
			push_error("Body still rendering")
			get_tree().quit(1)
			return
	await get_tree().create_timer(9.2).timeout
	await save("dark")
	for portrait: CombatRemains in portraits:
		if portrait.modulate.r >= .5:
			push_error("Body did not darken")
			get_tree().quit(1)
			return
	print("Twenty frozen, darkened bodies")
	get_tree().quit()


func save(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/fall24_" + id + ".png")
