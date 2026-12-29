class_name DebugCommand
extends RefCounted
## One console command. `run` takes the words after the name and returns the reply.

var usage: String = ""
var help: String = ""
var run: Callable = Callable()
