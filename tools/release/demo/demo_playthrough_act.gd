class_name DemoPlaythroughAct
extends PlaythroughAct1
## Act 1 as the demo has it: the bridge does not lead anywhere, it ends the run.


func _open_bridge() -> bool:
	if not await _wait_stage("bridge", "gate"):
		return false
	var gate: Vector2 = Vector2.INF
	for marker: MapMarker in _me.location("river_bridge").markers(StorySpot.MARKER):
		if marker.text("id") == "millrace.bridge.gate":
			gate = marker.global_position()
	if not await _me.go(gate, 3.0) or not await _me.use(_place(&"millrace.bridge.gate")):
		return false
	return await _me.bot.wait_until(_has_crossed, 150.0)


func _has_crossed() -> bool:
	return GameFlow.state == GameFlow.State.ENDING
