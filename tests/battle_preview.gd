extends Node
## Visual check of the battle screen: starts a wild battle and keeps pressing
## "accept" (which also picks the focused menu button) until it ends.
## Render: godot --path . --write-movie out.png --fixed-fps 30 res://tests/battle_preview.tscn

@export var player_species := "gigi"
@export var foe_species := "cleo"


func _ready() -> void:
	GameState.new_game("liandro", 1)
	GameState.party[0] = Monster.create(player_species, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var engine := BattleEngine.wild(foe_species, 5, rng)
	_press_forever()
	var outcome := await BattleScene.run(self, engine)
	print("outcome ", outcome)
	get_tree().quit()


func _press_forever() -> void:
	while true:
		await get_tree().create_timer(0.7).timeout
		var e := InputEventAction.new()
		e.action = "ui_accept" if get_viewport().gui_get_focus_owner() else "accept"
		e.pressed = true
		Input.parse_input_event(e)
		await get_tree().process_frame
		var r := InputEventAction.new()
		r.action = e.action
		r.pressed = false
		Input.parse_input_event(r)
