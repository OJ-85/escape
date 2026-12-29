class_name CombatImpact
extends RefCounted
## What everyone sees and hears when a melee hit lands, whoever dealt it.

## Damage types that share a sound. The others have one named after them.
const SOUNDS: Dictionary[StringName, String] = {
	DamageInfo.SLASH: "hit_blade",
	DamageInfo.PIERCE: "hit_blade",
	DamageInfo.BITE: "hit_blade",
}


static func was_blocked(info: DamageInfo) -> bool:
	return info.meta.has(CombatDamage.META_BLOCKED)


## Call it after the hit has been dealt. Hit-stop and shake only come when the player is in it.
static func show(attacker: Node, target: Node, info: DamageInfo, hit_stop_seconds: float) -> void:
	var blocked: bool = was_blocked(info)
	var sound: String = "hit_%s" % info.type
	if blocked:
		sound = "block"
	elif SOUNDS.has(info.type):
		sound = SOUNDS[info.type]
	Services.audio.play_at(StringName("sfx.combat." + sound), info.position, info.level)
	var effect: StringName = &"fx.combat.block" if blocked else &"fx.combat.hit"
	Events.fx.effect_requested.emit(
		effect, info.position, info.level, {"direction": info.direction, "type": info.type}
	)
	if _is_player(target) or _is_player(attacker):
		Events.fx.hit_stop_requested.emit(hit_stop_seconds)
		_shake(info.amount)


static func _is_player(node: Node) -> bool:
	return Components.entity_of(node).is_in_group(Groups.PLAYER)


static func _shake(damage: float) -> void:
	var tuning: TuningTable = CombatDamage.tuning()
	var strength: float = minf(
		damage * tuning.number("shake.per_damage"), tuning.number("shake.limit")
	)
	if strength > 0.0:
		Events.fx.shake_requested.emit(strength, tuning.number("shake.seconds"))
