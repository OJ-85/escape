extends GutTest
## How close the camera comes in a fight.

const ASPECT: float = 16.0 / 9.0


func test_it_comes_close_but_loses_nobody() -> void:
	var near: Array[Vector2] = [Vector2(2, 1), Vector2(-3, 0)]
	assert_eq(CombatCamera.width_for(near, 3.0, 22.0, 30.0), 22.0)
	var above: Array[Vector2] = [Vector2(2, 1), Vector2(0, -4.5)]
	assert_almost_eq(CombatCamera.width_for(above, 3.0, 22.0, 30.0), 15.0 * ASPECT, 0.01)
	var far: Array[Vector2] = [Vector2(0, 11)]
	assert_eq(CombatCamera.width_for(far, 3.0, 22.0, 30.0), 30.0, "never further than usual")
