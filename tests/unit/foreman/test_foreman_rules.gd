extends GutTest
## The rules of the Foreman that need no world.


func test_every_crack_leaves_a_gap() -> void:
	assert_almost_eq(ForemanBehaviour.plate_share(0.1, 0.05, 0), 0.1, 0.001)
	assert_almost_eq(ForemanBehaviour.plate_share(0.1, 0.05, 4), 0.3, 0.001)
	assert_eq(ForemanBehaviour.plate_share(0.1, 0.05, 100), 1.0, "never more than the blow")


func test_a_single_blast_does_not_decide_the_fight() -> void:
	var def: EnemyDef = Content.enemies.get_def(&"enemy.foreman") as EnemyDef
	var tuning: TuningTable = Content.tuning(&"industrial")
	var blast: float = tuning.number("blast.damage") * tuning.number("blast.infected_factor")
	assert_lt(blast * def.param("machine_factor"), def.health * 0.15)


func test_the_slam_can_be_outrun() -> void:
	var def: EnemyDef = Content.enemies.get_def(&"enemy.foreman") as EnemyDef
	var way_out: float = def.param("slam_radius_m") - def.param("slam_nearest_m")
	assert_lt(way_out / def.param("special_windup_s"), 2.5, "metres per second, less than a walk")
