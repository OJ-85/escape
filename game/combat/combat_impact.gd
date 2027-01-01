class_name CombatImpact
extends RefCounted
## What everyone sees and hears when a melee hit lands, whoever dealt it.

## Damage types that share a sound. The others have one named after them.
const SOUNDS: Dictionary[StringName, String] = {
	DamageInfo.SLASH: "hit_blade",
	DamageInfo.PIERCE: "hit_pierce",
	DamageInfo.BITE: "hit_blade",
}


static func was_blocked(info: DamageInfo) -> bool:
	return info.meta.has(CombatDamage.META_BLOCKED)


## Call it after the hit has been dealt. Hit-stop and shake only come when the player is in it.
static func show(attacker: Node, target: Node, info: DamageInfo, hit_stop_seconds: float) -> void:
	var blocked: bool = was_blocked(info)
	var steel := not blocked and _is_steel(target)
	var sound: String = "hit_%s" % info.type
	if blocked:
		sound = "block"
	elif steel:
		sound = "hit_steel"
	elif SOUNDS.has(info.type):
		sound = SOUNDS[info.type]
	elif is_heavy(info):
		sound = "hit_heavy"
	Services.audio.play_at(StringName("sfx.combat." + sound), info.position, info.level)
	var effect: StringName = &"fx.combat.block" if blocked else &"fx.combat.hit"
	Events.fx.effect_requested.emit(
		effect,
		info.position,
		info.level,
		{
			"direction": info.direction,
			"type": info.type,
			"target": target,
			"limb": info.limb,
			"steel": steel,
			"parried": info.meta.has(CombatDamage.META_PARRIED),
			"harmless": info.amount <= 0.0
		}
	)
	if _is_player(target) or _is_player(attacker):
		var weight: float = 1.0
		if not blocked and _has_fallen(target):
			weight = CombatDamage.tuning().number("hit_stop.fatal_scale")
		Events.fx.hit_stop_requested.emit(hit_stop_seconds * weight)
		_shake(info, weight)


## Whether a blow has the weight of a sledgehammer behind it.
static func is_heavy(info: DamageInfo) -> bool:
	if info.type != DamageInfo.BLUNT or info.amount <= 0.0:
		return false
	return info.stagger >= Content.tuning(&"audio").number("cues.heavy_stagger")


static func _is_steel(target: Node) -> bool:
	var def: EnemyDef = Components.entity_of(target).get(&"def") as EnemyDef
	return def != null and def.has_tag(&"machine")


static func _is_player(node: Node) -> bool:
	return Components.entity_of(node).is_in_group(Groups.PLAYER)


static func _has_fallen(target: Node) -> bool:
	var health: HealthComponent = HealthComponent.of(target)
	return health != null and health.is_dead()


static func _shake(info: DamageInfo, weight: float) -> void:
	var tuning: TuningTable = CombatDamage.tuning()
	var strength: float = minf(
		info.amount * weight * tuning.number("shake.per_damage"), tuning.number("shake.limit")
	)
	if strength > 0.0:
		Events.fx.shake_requested.emit(strength, tuning.number("shake.seconds"))
		Events.fx.kick_requested.emit(info.direction, strength)
