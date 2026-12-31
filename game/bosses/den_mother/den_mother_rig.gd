class_name DenMotherRig
extends ArtRig
## Combat stays on the behaviour clock. A blow or a stagger can cut a display short.

var shell: DenShell
var _mother: Infected
var _asleep := false
var _roots: Array[Line2D] = []
var _opening: float = 0.0


func _ready() -> void:
	super()
	_mother = get_parent() as Infected
	shell = DenShell.new()
	socket(&"torso").add_child(shell)
	shell.light_mask = _shadow.light_mask
	for i: int in 5:
		var root := Line2D.new()
		root.width = 3.8 - .36 * i
		root.default_color = Color("65352f") if i % 2 == 0 else Color("89604c")
		root.antialiased = true
		root.width_curve = Curve.new()
		root.width_curve.add_point(Vector2(0, .92))
		root.width_curve.add_point(Vector2(.71, .64))
		root.width_curve.add_point(Vector2(1, .08))
		add_child(root)
		move_child(root, 0)
		_roots.append(root)


func show_state(state: int) -> void:
	if state != Infected.State.ATTACK:
		set_only_gait(&"")
	super(state)
	if _asleep and state in DenMotherBehaviour.FREE:
		_opening = 4.0
		play(&"intro")
	_asleep = state == Infected.State.DORMANT
	if state == Infected.State.DEAD:
		_stances.clear()
		play(&"death_scene")


func _add_gait(delta: float) -> void:
	# Leave the held corpse completely still, even while the idle loop would breathe.
	if _action != &"death_scene":
		super(delta)


func charge() -> void:
	release()
	set_only_gait(&"special")


func finish_swing(seconds: float) -> void:
	if _only_gait == &"special":
		set_only_gait(&"")
	super(seconds)


func wall_impact(open: bool) -> void:
	set_only_gait(&"")
	play(&"wall_hit")
	if open:
		set_stance(&"split")


func call_brood() -> void:
	if _action in [&"", &"intro", &"wake"] and _only_gait == &"":
		play(&"brood_call")


func _process(delta: float) -> void:
	super(delta)
	_opening = maxf(_opening - delta, 0)
	if _mother == null or not _notifier.is_on_screen():
		return
	var health := HealthComponent.of(_mother)
	var mind := _mother.behaviour as DenMotherBehaviour
	if health == null or mind == null:
		return
	var lit := _mother.state != Infected.State.DEAD and mind.is_in_light()
	var split := (
		_mother.state == Infected.State.STAGGER and mind.is_dark() and mind.is_soft() and not lit
	)
	if _mother.state == Infected.State.STAGGER and not split:
		set_stance(&"dazed" if lit else &"")
	display(health.health / health.max_health, lit, split, delta)


func display(fraction: float, lit: bool, split: bool, delta: float) -> void:
	shell.light_mask = _shadow.light_mask
	shell.phase = 2 if fraction <= 1.0 / 3 else 1 if fraction <= 2.0 / 3 else 0
	shell.light = move_toward(shell.light, float(lit), delta * 4)
	shell.split = move_toward(shell.split, float(split), delta * 6)
	shell.spent = clampf(_action_share, 0, 1) if _action == &"death_scene" else 0.0
	shell.pulse = _clock * (1.3 - shell.spent)
	shell.wires = sin(PI * _action_share) if _action == &"tear_wiring" else 0.0
	shell.queue_redraw()
	var length := 1.0 + _opening * .25 if _opening > 0 else 2.0 if _asleep else 1.0
	for i: int in _roots.size():
		var y := (i - 2) * .28
		var lag := sin(_clock * 2.4 + i * 1.9) * (1.0 - shell.spent)
		var root := _roots[i]
		root.light_mask = _shadow.light_mask
		root.points = PackedVector2Array(
			[
				Vector2(-.37, y * .72) * Units.PER_METRE,
				Vector2(-.93, y + .09 * lag) * Units.PER_METRE,
				Vector2(-1.32 * length, 1.39 * y + .16 * lag) * Units.PER_METRE,
				Vector2((-1.4 - .14 * (i % 3)) * length, 1.66 * y) * Units.PER_METRE,
			]
		)
