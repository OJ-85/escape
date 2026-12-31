class_name HumanRig
extends ArtRig
## Heads scan across the line of travel. Keep the weapon close until a target is found.

const TRIM := {
	"trooper": Color("bad1d6"),
	"scavenger": Color("c47540"),
	"gunman": Color("dcaf51"),
	"ferryman": Color("80aaa7"),
	"acolyte": Color("d9d2b9")
}

var _fighter: Human
var _long := false
var _woman := false
var _loading := false
var _in_squad := false
var _cover := HumanGunplay.Step.OPEN
var _collar: Node2D
var _cap: Node2D


func dress(traits: HumanTraits) -> void:
	_fighter = get_parent() as Human
	var identity := _who()
	if _fighter != null and _fighter.saveable.save_id != &"":
		identity = String(_fighter.saveable.save_id)
	outfit(traits.look, hash(identity) % 2 == 0)
	_long = traits.holds == &"sprite.weapons.rifle"
	hold(&"hand_r", traits.holds)
	_clock = (hash(identity) % 253) / 64.
	_phase = fposmod(_clock, 1.0)
	_tempo = .95 + _phase * .1
	if _fighter != null and _fighter.gun != null:
		if not Events.combat.attack_started.is_connected(_on_shot):
			Events.combat.attack_started.connect(_on_shot)


func outfit(look: StringName, woman: bool) -> void:
	wear(look)
	_woman = woman
	_body.scale = Vector2(.962, .918) if woman else Vector2(1.025, 1.058)
	if _cap == null:
		_collar = Node2D.new()
		socket(&"torso").add_child(_collar)
		_collar.draw.connect(_seams)
		_cap = Node2D.new()
		socket(&"head").add_child(_cap)
		_cap.draw.connect(_headgear)
	for detail: Node2D in [_collar, _cap]:
		detail.light_mask = _shadow.light_mask
		detail.queue_redraw()


func hold(hand: StringName, sprite_id: StringName) -> void:
	super(hand, sprite_id)
	if _held.has(hand):
		var weapon := _held[hand]
		weapon.modulate = Color(1.38, 1.35, 1.31)
		weapon.draw.connect(_glint.bind(weapon, sprite_id))
		weapon.queue_redraw()


func _glint(weapon: Sprite2D, id: StringName) -> void:
	var steel := Color("a8aba5")
	match id:
		&"sprite.weapons.rifle":
			weapon.draw_line(Vector2(51, -1), Vector2(94, -1), steel, 2.4, true)
			weapon.draw_rect(Rect2(85, -3, 4, 6), Color("bbc6c6"))
		&"sprite.weapons.pistol":
			weapon.draw_line(Vector2(0, -2), Vector2(32, -2), steel, 3.8, true)
			weapon.draw_rect(Rect2(24, -4, 5, 8), Color("babaaa"))
		&"sprite.weapons.pipe":
			weapon.draw_line(Vector2(66, -2), Vector2(95, -2), steel, 3.0, true)
			weapon.draw_rect(Rect2(91, -6, 9, 12), Color("944a39"))
		&"sprite.weapons.kitchen_knife":
			weapon.draw_line(Vector2(24, -3), Vector2(54, -2), Color("dfdcca"), 3.2, true)


func _seams() -> void:
	var cloth: Color = TRIM.get(_outfit, Color("968475"))
	for sign_y: int in [-1, 1]:
		var start := Vector2(-14, 29 * sign_y)
		var end := Vector2(7, 30 * sign_y)
		if _outfit == "trooper":
			_collar.draw_line(start, end, Color("253241"), 11, true)
			_collar.draw_line(start, end, cloth, 5, true)
		elif _outfit == "acolyte":
			for i: int in 4:
				var bead := Vector2(-22 - 6 * i, (34 - 4 * i) * sign_y)
				_collar.draw_circle(bead, 4, Color("352c25"))
				_collar.draw_circle(bead, 2.8, cloth)
		elif _outfit == "ferryman":
			_collar.draw_line(start, Vector2(8, 20 * sign_y), cloth, 7, true)
		elif sign_y == -1:
			_collar.draw_line(start, end + Vector2(-1, 5), cloth, 8, true)


func _headgear() -> void:
	var trim: Color = TRIM.get(_outfit, Color("968475"))
	if _woman:
		var tie := Vector2(-22, -7)
		_cap.draw_circle(tie, 11, Color("292420"))
		_cap.draw_circle(tie + Vector2(-1, 0), 8, Color("594236"))
		_cap.draw_arc(tie, 7, -1.6, 1.6, 12, trim, 2.7, true)
	match _outfit:
		"trooper":
			_cap.draw_line(Vector2(15, -13), Vector2(16, 13), trim, 4, true)
			_cap.draw_line(Vector2(13, -9), Vector2(13, 3), Color("e2e4d4"), 2, true)
		"gunman":
			_cap.draw_arc(Vector2(10, 0), 16, -.98, 1.12, 12, trim, 6, true)
		"scavenger":
			_cap.draw_polyline(
				PackedVector2Array([Vector2(-34, 13), Vector2(-17, 5), Vector2(-14, -9)]),
				trim,
				6,
				true
			)
		"ferryman":
			_cap.draw_arc(Vector2.ZERO, 21, .3, TAU - .35, 24, trim, 5, true)
		"acolyte":
			_cap.draw_line(Vector2(-44, 0), Vector2(12, 0), trim, 4, true)


func show_mood(human: Human) -> void:
	release()
	set_only_gait(&"")
	set_stance(&"")
	_cover = HumanGunplay.Step.OPEN
	_loading = false
	_in_squad = false
	match human.state:
		Human.State.INVESTIGATE:
			set_stance(&"search")
		Human.State.FLEE:
			set_only_gait(&"flee")
		Human.State.SURRENDER:
			set_stance(&"surrender")
		Human.State.FIGHT:
			if human.gun != null:
				set_stance(&"aim_long" if _long else &"aim")
			if human.brain.state_seconds == 0.0:
				play(&"notice")
		Human.State.DEAD:
			_stances.clear()


func swing(animation: StringName, windup: float, after: float) -> void:
	if _outfit == "acolyte" and animation == &"attack_light":
		animation = &"stab"
	super(animation, windup, after)


func _on_shot(attacker: Node, kind: StringName) -> void:
	if attacker == _fighter and kind == &"shoot":
		play(&"fire_rifle" if _long else &"fire_pistol")


func _process(delta: float) -> void:
	if _fighter != null:
		if _fighter.state == Human.State.FIGHT:
			_fight()
		elif _fighter.state == Human.State.IDLE:
			set_only_gait(&"patrol" if _fighter.mover.moving else &"")
	super(delta)


func _fight() -> void:
	if _fighter.brain.chant.is_going():
		return
	if _fighter.squad != null and not _in_squad and _action in [&"", &"notice"]:
		play(&"signal")
	_in_squad = _fighter.squad != null
	if _fighter.attacker.is_blocking():
		set_stance(&"block")
		return
	if _fighter.gun == null:
		set_stance(&"")
		return
	var gun := _fighter.gun
	var step := _fighter.brain.gunplay.step
	if _cover != step:
		_cover = step
		set_only_gait(&"crouch_walk" if step == HumanGunplay.Step.PEEK else &"")
		if _action in [&"", &"notice", &"signal"]:
			if step == HumanGunplay.Step.COVERED:
				play(&"cover_in")
			elif step == HumanGunplay.Step.PEEK:
				play(&"cover_peek")
	if gun.is_reloading() and not _loading:
		play(&"reload_rifle" if _long else &"reload_pistol", gun.def.reload_seconds)
	if _loading and not gun.is_reloading() and _action.begins_with("reload_"):
		release()
	_loading = gun.is_reloading()
	if step == HumanGunplay.Step.COVERED:
		set_stance(&"crouch")
	else:
		set_stance(&"aim_long" if _long else &"aim")


func _add_gait(delta: float) -> void:
	if not _action.begins_with("dead"):
		super(delta)


func _add_stances(delta: float) -> void:
	if _action == &"" or _action.begins_with("fire_"):
		super(delta)


func set_stance(animation: StringName) -> void:
	if animation == &"chant" and _stance != animation:
		play(&"call")
	super(animation)
