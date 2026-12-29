class_name PlayerModifiers
extends RefCounted
## Factors that other features put on the player's numbers, such as a heavy backpack that slows
## or a perk that saves stamina. Every callable takes nothing and returns a float.

var speed: Array[Callable] = []
var stamina_cost: Array[Callable] = []
var stamina_regen: Array[Callable] = []


## The product of all factors. Those of features that have been freed no longer count.
static func total(factors: Array[Callable]) -> float:
	var result: float = 1.0
	for factor: Callable in factors:
		if factor.is_valid():
			result *= maxf(factor.call() as float, 0.0)
	return result
