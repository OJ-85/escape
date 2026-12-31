class_name InfectedCrawlerRig
extends InfectedAmbushRig
## In the dark just the ends of the hands poke out. A lamp still reveals the whole animal.

var _tips: Dictionary[StringName, Sprite2D] = {}
var _covered: bool = false
var _bite_period: float = 1.0


func _ready() -> void:
	super()
	for side: StringName in [&"hand_l", &"hand_r"]:
		var tip := Assets.sprite(_arms[side].lower)
		# The wrist ends at column 46 in the 76 by 44 forearm painting.
		tip.region_enabled = true
		tip.region_rect = Rect2(46, 0, 30, 44)
		tip.offset.x += 46
		# The dark nails disappear against asphalt without a little reflected light.
		tip.self_modulate = Color(2.9, 2.45, 2.1)
		tip.material = _lit
		add_child(tip)
		_tips[side] = tip
	_expose()


func show_state(state: int) -> void:
	if _stance == &"grip":
		_stances.erase(_stance)
	super(state)
	# Infected selects the actual swing just after entering ATTACK.
	if state != Infected.State.ATTACK:
		_covered = false
		_expose()


func _process(delta: float) -> void:
	super(delta)
	_expose()


func _expose() -> void:
	if _is_waiting:
		_covered = modulate.a <= hint
	var reveal := 1.0
	if _covered:
		if _is_waiting:
			reveal = 0.0
		elif _action == &"grab":
			reveal = smoothstep(.28, .63, _action_share)
	_body.modulate.a = reveal
	_shadow.modulate.a = reveal
	for side: StringName in _tips:
		var tip := _tips[side]
		tip.visible = reveal < 1.0
		if tip.visible:
			var forearm := _arms[side]._lower
			tip.transform = _body.transform * forearm.transform
			# The hand reaches out from cover before we see the elbow.
			tip.position.x -= Units.m(.36) * (1.0 - reveal)
			tip.light_mask = forearm.light_mask
			tip.modulate.a = (1.0 - reveal) * maxf(1, .78 / maxf(.01, modulate.a))


func bite(period: float) -> void:
	# Restart on each real bite. This also accounts for slower simulation far from the player.
	release()
	_covered = false
	_stances.clear()
	set_stance(&"grip")
	_stances[&"grip"] = 1.0
	_bite_period = period
	_clock = 0.0


func bite_share() -> float:
	return minf(_clock / _bite_period, 1.0)


func _add_clip(animation: StringName, weight: float) -> void:
	if animation == &"grip":
		def.clips[animation].add_to(_pose, bite_share(), weight)
	else:
		super(animation, weight)


func finish_swing(seconds: float) -> void:
	if _stance == &"grip":
		_stances.erase(&"grip")
		set_stance(&"")
		play(&"thrown_off")
	elif _action == &"grab":
		play(&"miss")
	else:
		super(seconds)
