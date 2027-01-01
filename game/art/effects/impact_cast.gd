class_name ImpactCast
extends RefCounted
## Pick a mark from the contact the simulation already resolved. Never cast another ray.


static func target(node: Node, limb: StringName, steel: bool) -> StringName:
	if node is MapWindow:
		return &"glass"
	if node is MapDoor:
		var marker := (node as MapDoor).marker
		return &"metal" if marker != null and marker.text("key") != "" else &"wood"
	if node is HideoutBarricade:
		return &"wood"
	if steel:
		return &"metal"
	if is_instance_valid(node):
		var body := CombatBody.of(node)
		if body != null:
			var material: String = (
				CombatDamage.tuning().table("bodies.%s" % body.profile)["material"] as String
			)
			if material == "wood":
				return &"wood"
			if material == "armoured":
				return &"metal"
	return &"bone" if limb == CombatDamage.HEAD else &"flesh"


static func terrain(tile: String) -> StringName:
	match tile.get_slice(".", 2).trim_suffix("_b"):
		"water":
			return &"water"
		"grass", "forest", "mud", "growth", "gravel", "dirt", "corn", "fern", "scorched":
			return &"earth"
		"wall_metal", "roof_metal", "floor_grate":
			return &"metal"
		"floor_gym", "floor_wood", "wall_wood":
			return &"wood"
		"glass":
			return &"glass"
	return &"stone"


static func pick(
	tree: SceneTree, id: StringName, at: Vector2, level: Layers.Level, params: Dictionary
) -> StringName:
	match id:
		&"fx.combat.parry":
			return &"parry"
		&"fx.combat.block":
			return &"block"
		&"fx.combat.hit":
			return target(
				params.get("target") as Node, params.get("limb", &""), params.get("steel", false)
			)
		&"fx.weapons.glass":
			return &"glass"
		&"fx.weapons.wall":
			var normal: Vector2 = params.get("direction", Vector2.ZERO)
			return terrain(AudioSurface.tile_at(tree, at - normal * 2, level))
		&"fx.dust":
			var ground := terrain(AudioSurface.tile_at(tree, at, level))
			if ground in [&"water", &"earth"]:
				return ground
	return &""
