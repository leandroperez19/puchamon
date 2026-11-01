extends Node
## End-to-end check of the M1 slice, driven by fake button presses. Run:
##   godot --headless --path . res://tests/world_test.tscn
## Uses save slot "test" (user://save_test.json), never your real slots.
## Scene changes free the current scene, so the actual test runs from a node
## attached to the root (tests/world_test_runner.gd).


func _ready() -> void:
	var runner := Node.new()
	runner.name = "WorldTestRunner"
	runner.set_script(load("res://tests/world_test_runner.gd"))
	get_tree().root.add_child.call_deferred(runner)
