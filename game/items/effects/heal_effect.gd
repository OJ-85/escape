extends ItemEffect
## Restores health.


func can_apply(user: Node, amount: float) -> bool:
	var health: HealthComponent = HealthComponent.of(user)
	return (
		amount > 0.0
		and health != null
		and not health.is_dead()
		and health.health < health.max_health
	)


func apply(user: Node, amount: float) -> void:
	HealthComponent.of(user).heal(amount)
