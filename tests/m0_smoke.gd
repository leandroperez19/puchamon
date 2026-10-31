extends Node
## Headless smoke test for M0. Run:
##   godot --headless --path . res://tests/m0_smoke.tscn
## Prints PASS/FAIL lines and quits with exit code 0/1.

var _failures := 0


func _ready() -> void:
	SaveManager.delete(SaveManager.AUTOSAVE)
	GameState.reset("crispo")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var player = main.get_node("Player")

	_check(Data.leaders_for("crispo") == ["pollo", "g8", "liandro"], "leader order without Crispo")
	_check(Data.leaders_for("liandro") == ["pollo", "g8", "crispo"], "leader order without Liandro")

	Input.action_press("move_right")
	await get_tree().create_timer(0.5).timeout
	Input.action_release("move_right")
	await get_tree().create_timer(0.3).timeout
	_check(player.cell.x >= 16 and player.cell.y == 9, "player walked right (cell %s)" % player.cell)
	_check(player.facing == "right", "player faces right")

	var accept := InputEventAction.new()
	accept.action = "accept"
	accept.pressed = true
	Input.parse_input_event(accept)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(GameState.player_id == "pollo", "A switches Crispo -> Pollo")

	var saved := SaveManager.peek(SaveManager.AUTOSAVE)
	_check(saved.get("player_id") == "pollo", "autosave has Pollo")
	_check(int(saved.get("position", [0])[0]) == player.cell.x, "autosave has position")

	Settings.set_locale("en")
	_check(tr("M0_LEADERS") == "Town leaders", "English translation")
	Settings.set_locale("es")
	_check(tr("M0_LEADERS") == "Jefes de pueblo", "Spanish translation")

	SaveManager.delete(SaveManager.AUTOSAVE)
	print("RESULT: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
	get_tree().quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1
