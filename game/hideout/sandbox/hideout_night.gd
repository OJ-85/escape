extends HideoutSandbox
## The same building in the dark, claimed and fitted out. For looking at everything at once.

const FITTINGS: Dictionary[StringName, Vector2] = {
	&"fitting.uv_lamp": Vector2(-150, 60),
	&"fitting.trap_spikes": Vector2(-80, 150),
	&"fitting.trap_jaws": Vector2(-20, 150),
	&"fitting.trap_shock": Vector2(40, 150),
	&"fitting.trap_fire": Vector2(100, 150),
}


func _enter_tree() -> void:
	add_to_group(LightingSystem.PRESENTED_GROUP)
	super()


func golden_setup(params: Dictionary) -> void:
	super(params)
	for id: StringName in FITTINGS:
		var fitting: HideoutFitting = HideoutFitting.place(
			world, id, FITTINGS[id], Layers.Level.STREET
		)
		if fitting is HideoutLamp:
			(fitting as HideoutLamp).switch(true)
		else:
			fitting.home().power.connect_load(fitting.load_id(), fitting.def.load_w)
