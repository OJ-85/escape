extends GutTest
## The line moves while the player stands in it, and one after another.

var line: PaperLine = null
var calls: Array[StringName] = []


func before_each() -> void:
	calls.clear()
	line = PaperLine.new([&"npc.a", &"npc.b"] as Array[StringName])
	line.called.connect(func(who: StringName) -> void: calls.append(who))


func _stand(seconds: float, in_place: bool = true) -> void:
	for _step: int in roundi(seconds * 10.0):
		line.advance(0.1, in_place)


func test_nobody_is_called_before_the_player_has_joined() -> void:
	_stand(60.0, false)
	assert_eq(calls, [] as Array[StringName])
	assert_false(line.is_out_of_place(false), "somebody on the way there breaks no rule")


func test_each_waits_for_the_one_before() -> void:
	_stand(60.0)
	assert_eq(calls, [&"npc.a"] as Array[StringName], "the tent is taken")
	assert_eq(line.place(), 1)
	line.is_busy = false
	_stand(60.0)
	line.is_busy = false
	_stand(60.0)
	assert_eq(calls, [&"npc.a", &"npc.b", &""] as Array[StringName])
	assert_true(line.is_player_called)


func test_leaving_the_line_is_noticed_until_the_player_is_called() -> void:
	_stand(1.0)
	assert_true(line.is_out_of_place(false))
	assert_false(line.is_out_of_place(true))
	line.is_player_called = true
	assert_false(line.is_out_of_place(false))
