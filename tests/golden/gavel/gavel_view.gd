extends Node
## Gavel over the ground it has marked, and once more lying where it fell.


func golden_setup(params: Dictionary) -> void:
	var sandbox: Sandbox = Bot.load_sandbox("buffer/gavel")
	sandbox.add_to_group(&"senses_presented")
	sandbox.start_hour = 20.0
	add_child(sandbox)
	# The map only loads what is near.
	var nest: Vector2 = (sandbox.get(&"field") as MapLocation).cell_to_world(Vector2i(40, 18))
	WorldStreamer.current(get_tree()).load_now(nest)
	var gavel: Gavel = sandbox.call(&"gavel") as Gavel
	var spot: Vector2 = sandbox.player.global_position + Vector2(Units.m(2.0), Units.m(-1.0))
	gavel.act = Gavel.Act[params["act"] as String]
	gavel.global_position = spot + Vector2(Units.m(1.2), Units.m(-0.8))
	gavel.global_rotation = 2.6
	var mark: GavelMark = gavel.get(&"_mark") as GavelMark
	var look: GavelLook = gavel.look as GavelLook
	if gavel.act == Gavel.Act.MARK:
		mark.show_at(spot, 2.2)
		mark.share = 0.5
	else:
		look.height = 0.0
	look.set_process(false)
	# It only has to look alive here.
	HumanSystem.current(get_tree()).set_physics_process(false)
	for marks: Node in find_children("*", "MilitaryMineMarks", true, false):
		marks.set_process(false)
	for lamp: WorldLight in find_children("*", "WorldLight", true, false):
		lamp.flicker = 0.0
		lamp.energy = lamp.brightness
