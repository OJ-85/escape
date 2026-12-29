class_name CombatMercy
extends Node
## Right after a blow of an infected, the player shrugs off others that are no heavier. A crowd
## stays dangerous, but nobody goes from healthy to dead within a second. Part of the player.

const TEAM: StringName = &"infected"

var _left: float = 0.0
var _last_amount: float = 0.0
## What the blow under way would do without armour and perks.
var _amount: float = 0.0


func _ready() -> void:
	var health: HealthComponent = HealthComponent.of(self)
	# First, so that the others see a blow that does nothing.
	health.modifiers.push_front(_soften)
	health.damaged.connect(_on_damaged)


func _physics_process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)


func _soften(info: DamageInfo) -> void:
	_amount = info.amount
	if _left > 0.0 and info.team == TEAM and info.amount <= _last_amount:
		info.amount = 0.0
		info.stagger = 0.0
		info.knockback = 0.0


func _on_damaged(info: DamageInfo) -> void:
	# A blocked blow takes little and gives no rest.
	var tuning: TuningTable = CombatDamage.tuning()
	if info.team == TEAM and info.amount >= tuning.number("mercy.minimum"):
		_left = tuning.number("mercy.seconds")
		_last_amount = _amount
