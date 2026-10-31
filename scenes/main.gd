extends Node2D
## M0 test room: proves rendering, input (keyboard/pad/touch), translations,
## saving and the Android export. Replaced by the title screen in M1.

const ROOM := Vector2i(30, 17)
const SPAWN := Vector2i(14, 9)
const ORDER := ["crispo", "pollo", "g8", "liandro"]

@onready var player = $Player
@onready var info: Label = $HUD/Info


func _ready() -> void:
	player.bounds = Rect2i(Vector2i.ZERO, ROOM)
	player.cell = SPAWN
	player.position = Vector2(SPAWN * 16)
	if SaveManager.load_slot(SaveManager.AUTOSAVE):
		player.cell = GameState.position
		player.position = Vector2(player.cell * 16)
	player.set_character(GameState.player_id)
	player.stepped.connect(_on_stepped)
	_refresh_text()


func _draw() -> void:
	for y in ROOM.y:
		for x in ROOM.x:
			var light := (x + y) % 2 == 0
			draw_rect(Rect2(x * 16, y * 16, 16, 16), Color("6a994e") if light else Color("588a43"))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("accept"):
		var i := (ORDER.find(GameState.player_id) + 1) % ORDER.size()
		GameState.player_id = ORDER[i]
		player.set_character(GameState.player_id)
		SaveManager.autosave()
		_refresh_text()
	elif event.is_action_pressed("cancel"):
		Settings.set_locale("en" if Settings.locale == "es" else "es")
		_refresh_text()


func _on_stepped(cell: Vector2i) -> void:
	GameState.position = cell
	SaveManager.autosave()


func _refresh_text() -> void:
	var who := tr(Data.CHARACTERS[GameState.player_id].name_key)
	var leaders := ", ".join(Data.leaders_for(GameState.player_id).map(
			func(id): return tr(Data.CHARACTERS[id].name_key)))
	info.text = "%s\n%s\n%s  |  %s: %s" % [tr("M0_HELLO"), tr("M0_HINT"), who, tr("M0_LEADERS"), leaders]
