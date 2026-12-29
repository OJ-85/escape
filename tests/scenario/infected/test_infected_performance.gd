extends ScenarioTest
## The budget: 150 infected with full behaviour inside a frame of 60 per second.

const FRAMES: int = 240


func test_150_hunting_infected_hold_the_frame_budget() -> void:
	await open_sandbox("infected/crowd")
	var all: Array[Node] = get_tree().get_nodes_in_group(Groups.INFECTED)
	assert_eq(all.size(), 150)
	HealthComponent.of(sandbox.player).invulnerable = true
	for node: Node in all:
		(node as Infected).perception.alert_to(sandbox.player)
		(node as Infected).set_state(Infected.State.CHASE)
	await seconds(0.5)
	# Scenarios do not wait for the clock, so the time between frames is the work in them.
	var times: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for frame: int in FRAMES:
		await get_tree().physics_frame
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	# The median, because other checks run on the same machine at the same time.
	var median: float = times[floori(FRAMES / 2.0)]
	gut.p("Frame: median %.2f ms, 95%% %.2f ms" % [median, times[floori(FRAMES * 0.95)]])
	assert_lt(median, 1000.0 / 60.0)
	var active: int = 0
	var hunting: int = 0
	for node: Node in all:
		active += int((node as Infected).detail == InfectedSystem.Detail.FULL)
		hunting += int((node as Infected).state in [Infected.State.CHASE, Infected.State.ATTACK])
	assert_eq(active, 150, "all with full behaviour")
	assert_gt(hunting, 100, "and most of them hunting")
