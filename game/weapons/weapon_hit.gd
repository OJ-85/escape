class_name WeaponHit
extends RefCounted
## What the mods of a weapon add to a hit that has landed.


static func apply_mods(weapon: WeaponStack, target: Node, hit: DamageInfo) -> void:
	if hit.meta.has(CombatDamage.META_BLOCKED):
		return
	for mod: WeaponModDef in weapon.mods():
		if mod == null:
			continue
		if not mod.extra_hit.is_empty():
			_hit_again(mod, target, hit)
		for kind: String in mod.wounds:
			if Rng.stream(&"weapons").randf() < (mod.wounds[kind] as float):
				wound(target, StringName(kind))


static func _hit_again(mod: WeaponModDef, target: Node, hit: DamageInfo) -> void:
	var type: StringName = StringName(mod.extra_hit["type"] as String)
	# Ultraviolet light harms nobody but the infected.
	if type == DamageInfo.UV and not target.is_in_group(Groups.INFECTED):
		return
	var health: HealthComponent = HealthComponent.of(target)
	if health == null or health.is_dead():
		return
	var info: DamageInfo = hit.copy()
	info.type = type
	info.amount = mod.extra_hit["amount"] as float
	info.stagger = mod.extra_hit.get("stagger", 0.0) as float
	info.knockback = 0.0
	info.meta[&"mod"] = mod.id
	health.apply_damage(info)


## The infected have no wounds of their own accord, so the first cut brings them.
static func wound(target: Node, kind: StringName, culprit: Node = null) -> void:
	var health: HealthComponent = HealthComponent.of(target)
	if health == null or health.is_dead():
		return
	var wounds: CombatWounds = CombatWounds.of(target)
	if wounds == null:
		wounds = CombatWounds.new()
		wounds.bleed_scale = CombatDamage.tuning().number("wounds.bleeding.foe_scale")
		target.add_child(wounds)
	wounds.culprit = culprit
	wounds.inflict(kind)
