extends GutTest


func _definition() -> ArtRigDef:
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://content/rigs/husk.json")
	)
	data.looks.sets = [{"pieces": ["torso", "arm_upper"], "looks": ["sample"]}]
	data.looks.dyes = {
		"sample":
		{"sheet": "coat", "puppet": "coat", "fabric": "#798232", "trim": "#c5e075", "cool": true}
	}
	var fixture := ArtRigDef.new()
	fixture.populate(data)
	return fixture


func _rig(fixture: ArtRigDef) -> ArtRig:
	var rig := ArtRig.new()
	rig.def = fixture
	add_child_autofree(rig)
	rig.set_process(false)
	return rig


func test_dye_reuses_the_sheet_and_preserves_the_skin_and_the_cut() -> void:
	var fixture := _definition()
	var a := _rig(fixture)
	var b := _rig(fixture)
	var garment := a._film._layers[1]
	var cloth := garment.material as ShaderMaterial
	assert_eq(garment.texture, Assets.texture(&"sheet.rigs.husk.idle.body_coat"))
	assert_eq(cloth, b._film._layers[1].material)
	assert_ne(cloth, a._film._layers[2].material)
	assert_eq(cloth.get_shader_parameter(&"fabric"), Color("#798232"))
	assert_eq(cloth.get_shader_parameter(&"cool"), true)
	a.play(&"dead")
	a.advance(.016)
	assert_eq(a._film._ghosts[1].material, cloth)
	assert_eq(a._film._layers[1].material, cloth)
	assert_eq(a._film._layers[1].texture, Assets.texture(&"sheet.rigs.husk.dead.body_coat"))
	a._film.half = true
	a.become("second")
	a.advance(.1)
	assert_eq(garment.texture, Assets.texture(&"sheet.rigs.husk.dead.body_coat_web"))
	assert_eq(garment.material, cloth)


func test_borrowed_sleeves_match_the_body_and_take_off_resets_the_material() -> void:
	var rig := _rig(_definition())
	var torso := rig.socket(&"torso") as Sprite2D
	var arm: ArtRigArm = rig._arms[&"hand_l"]
	assert_eq(torso.texture, Assets.texture(&"sprite.infected.husk_torso_coat"))
	assert_eq(torso.material, arm._upper.material)
	assert_ne(torso.material, arm._lower.material)
	rig.take_off()
	assert_eq(torso.material, arm._lower.material)
	assert_eq(arm._upper.material, torso.material)
	assert_eq(torso.material, rig._film._layers[1].material)
