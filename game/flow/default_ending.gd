extends FlowScreen
## A plain end screen, used until a feature registers a better one as `ending`.

var _ending_id: StringName = &""


func ending_setup(ending_id: StringName) -> void:
	_ending_id = ending_id


func _ready() -> void:
	build(&"flow.ending.title")
	var title_key: StringName = StringName("ending.%s.title" % _ending_id)
	if Localization.has_key(title_key):
		add_line(title_key)
	add_line(Localization.text(&"flow.ending.days", {"days": GameClock.day()}))
	add_button(&"flow.to_menu", _leave)


func _leave() -> void:
	flow().open_menu()
