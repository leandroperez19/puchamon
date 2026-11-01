extends Node
## Takes screenshots of the main screens into the folder given after "--".
## Needs a window (not --headless):
##   godot --path . res://tests/screenshots.tscn -- C:/some/folder
## Uses save slot "test".


func _ready() -> void:
	var runner := Node.new()
	runner.set_script(load("res://tests/screenshots_runner.gd"))
	get_tree().root.add_child.call_deferred(runner)
