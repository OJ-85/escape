extends HideoutSandbox
## A claimed hideout with two rescued people: one at home, one beside the player. More with the
## console command `companion`.


func _ready() -> void:
	super()
	# The hideout registers itself after the map is built.
	_people.call_deferred()


func _people() -> void:
	Debug.execute("hideout claim")
	Debug.execute("companion companions.thole here")
	Debug.execute("companion companions.thole home")
	Debug.execute("companion companions.teo here")
