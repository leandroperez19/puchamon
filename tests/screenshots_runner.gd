extends Node
## See tests/screenshots.gd.

var out_dir := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() else OS.get_user_data_dir()
	SceneRouter.go_to("res://scenes/title/title.tscn")
	await _wait(1.0)
	await _shot("01_title")
	var title := get_tree().current_scene
	(title._box.get_child(1) as Button).pressed.emit()
	await _wait(0.3)
	await _shot("01b_slots")
	(title._box.get_child(0) as Button).pressed.emit()
	await _wait(0.3)
	await _shot("01c_characters")

	GameState.new_game("liandro", "test")
	WorldMap.go("los_proceres", Vector2i(14, 14), "up")
	await _wait(1.5)
	await _shot("02_intro")
	await _advance_dialogs()
	await _shot("03_town")

	GameState.set_flag("intro_done")
	WorldMap.go("los_proceres", Vector2i(5, 8), "up")
	await _wait(0.8)
	await _shot("04_town_gym")

	WorldMap.go("heal_center", Vector2i(5, 3), "up")
	await _wait(0.8)
	_press("accept")
	await _wait(1.2)
	await _shot("05_nurse_menu")
	(Dialog._choices.get_child(2) as Button).pressed.emit()
	await _advance_dialogs()

	WorldMap.go("gym_proceres", Vector2i(5, 3), "up")
	await _wait(0.8)
	_press("accept")
	await _wait(1.5)
	await _shot("06_gym_leader")
	await _advance_dialogs(1)
	await _wait(1.2)
	await _shot("07_leader_battle")

	WorldMap.go("route1", Vector2i(12, 7), "up")
	await _wait(1.0)
	await _shot("08_route1")

	SaveManager.delete("test")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)


func _advance_dialogs(max_presses := 10) -> void:
	for i in max_presses:
		if not Dialog.active:
			return
		_press("accept")
		await _wait(0.5)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
