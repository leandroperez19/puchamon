extends Node
## Everything that belongs in a save file. SaveManager serializes to_dict()/from_dict().

const SAVE_VERSION := 1

var player_id := "crispo"
var map := "res://scenes/main.tscn"
var position := Vector2i.ZERO
var party: Array = []
var box: Array = []
var bag := {}
var money := 0
var flags := {}
var relics: Array = []
var curses: Array = []
var dex_seen := {}
var dex_caught := {}
var play_time := 0.0
var pollo_breakups := 0


func _process(delta: float) -> void:
	play_time += delta


func reset(new_player_id: String) -> void:
	from_dict({"player_id": new_player_id})


func flag(name: String) -> bool:
	return flags.get(name, false)


func set_flag(name: String, value := true) -> void:
	flags[name] = value


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"player_id": player_id,
		"map": map,
		"position": [position.x, position.y],
		"party": party,
		"box": box,
		"bag": bag,
		"money": money,
		"flags": flags,
		"relics": relics,
		"curses": curses,
		"dex_seen": dex_seen,
		"dex_caught": dex_caught,
		"play_time": play_time,
		"pollo_breakups": pollo_breakups,
	}


func from_dict(d: Dictionary) -> void:
	player_id = d.get("player_id", "crispo")
	map = d.get("map", "res://scenes/main.tscn")
	var pos: Array = d.get("position", [0, 0])
	position = Vector2i(int(pos[0]), int(pos[1]))
	party = d.get("party", [])
	box = d.get("box", [])
	bag = d.get("bag", {})
	money = int(d.get("money", 0))
	flags = d.get("flags", {})
	relics = d.get("relics", [])
	curses = d.get("curses", [])
	dex_seen = d.get("dex_seen", {})
	dex_caught = d.get("dex_caught", {})
	play_time = float(d.get("play_time", 0.0))
	pollo_breakups = int(d.get("pollo_breakups", 0))
