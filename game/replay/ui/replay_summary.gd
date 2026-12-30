class_name ReplaySummary
extends VBoxContainer
## The numbers of the run on its last page. Nothing for an ending that is not remembered.


func _ready() -> void:
	var run: ReplayRun = ReplayService.current().finished
	visible = run != null
	if visible:
		add_child(ReplayFacts.create(run))
