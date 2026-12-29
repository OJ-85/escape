extends InfectedBehaviour
## One body of the Drift. It has no will of its own: it goes where the horde goes, until it
## sees somebody. Without a horde it joins one or starts one, so nothing has to be saved.

var _mover: DriftMover = null


func setup(infected: Infected) -> void:
	super(infected)
	_mover = DriftMover.new(infected, infected.get_node("Agent") as NavigationAgent2D)
	_mover.apply_def(infected.def)
	infected.mover = _mover


func enter(state: Infected.State) -> void:
	super(state)
	_mover.is_flowing = false
	if state == Infected.State.DEAD and is_instance_valid(_mover.horde):
		_mover.horde.leave(body)


func think(delta: float) -> void:
	if not is_instance_valid(_mover.horde):
		_mover.horde = DriftHorde.join(body)
	if not body.state in [Infected.State.IDLE, Infected.State.INVESTIGATE]:
		super(delta)
		return
	var sense: InfectedPerception = body.perception
	sense.look(delta)
	if sense.sees_target and sense.awareness >= 1.0:
		if _mover.horde.alarm(sense.target):
			body.play(body.def.sound_notice)
		body.set_state(Infected.State.CHASE)
		return
	_mover.is_flowing = true


func hear(noise: NoiseEvent, loudness: float) -> void:
	if is_instance_valid(_mover.horde):
		_mover.horde.hear(noise, loudness)


## A lost trail is a matter for the horde.
func investigate(point: Vector2) -> void:
	body.set_state(Infected.State.IDLE)
	_mover.is_flowing = is_instance_valid(_mover.horde)
	if _mover.is_flowing:
		_mover.horde.lure(point, 0.0)
