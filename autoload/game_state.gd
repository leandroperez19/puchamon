extends Node
## Everything that belongs in a save file. SaveManager serializes to_dict()/from_dict().

const SAVE_VERSION := 2
const MAX_PARTY := 6
const START_MAP := "los_proceres"
## One chapa per town, in order.
const BADGES := ["badge_proceres", "badge_bellomonte", "badge_progreso"]

var player_id := "crispo"
var map := START_MAP
var position := Vector2i(12, 14)
var facing := "down"
## Where you wake up after losing every battle (updated by each heal center).
const DEFAULT_RESPAWN := {"map": "heal_center", "position": [5, 4]}
var respawn := DEFAULT_RESPAWN.duplicate(true)
var party: Array[Monster] = []
var box: Array[Monster] = []
var bag := {}
var money := 0
var flags := {}
var relics: Array = []
var curses: Array = []
var dex_seen := {}
var dex_caught := {}
var play_time := 0.0
var pollo_breakups := 0
var slot = 1


func _process(delta: float) -> void:
	play_time += delta


## Fresh game for a playable character: their pet as the starter, a few items.
func new_game(new_player_id: String, save_slot) -> void:
	from_dict({"player_id": new_player_id})
	slot = save_slot
	var pet := Monster.create(Data.CHARACTERS[new_player_id].pet, 5)
	party = [pet]
	mark_caught(pet.species_id)
	bag = {"potion": 3, "ball": 5, "remedy": 1}
	money = 300


func flag(name: String) -> bool:
	return flags.get(name, false)


func set_flag(name: String, value := true) -> void:
	flags[name] = value


func mark_seen(species_id: String) -> void:
	dex_seen[species_id] = true


func mark_caught(species_id: String) -> void:
	dex_seen[species_id] = true
	dex_caught[species_id] = true


func has_usable_monster() -> bool:
	return party.any(func(m): return not m.fainted())


func heal_party() -> void:
	for m in party:
		m.heal()


func item_count(id: String) -> int:
	return int(bag.get(id, 0))


func add_item(id: String, amount := 1) -> void:
	bag[id] = maxi(item_count(id) + amount, 0)


## Which of a leader's teams to use. Ziu-Ling has one; a friend's teams are
## for the 2nd, 3rd and 4th towns, picked by where they land in this playthrough.
func leader_tier(leader_id: String) -> int:
	return maxi(Data.leaders_for(player_id).find(leader_id) - 1, 0)


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"player_id": player_id,
		"map": map,
		"position": [position.x, position.y],
		"facing": facing,
		"respawn": respawn,
		"party": party.map(func(m): return m.to_dict()),
		"box": box.map(func(m): return m.to_dict()),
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
	map = d.get("map", START_MAP)
	# Saves from the M0 test room stored a scene path here.
	if map.begins_with("res://"):
		map = START_MAP
	var pos: Array = d.get("position", [12, 14])
	position = Vector2i(int(pos[0]), int(pos[1]))
	facing = d.get("facing", "down")
	respawn = d.get("respawn", DEFAULT_RESPAWN.duplicate(true))
	party.clear()
	for m in d.get("party", []):
		party.append(Monster.from_dict(m))
	box.clear()
	for m in d.get("box", []):
		box.append(Monster.from_dict(m))
	bag = d.get("bag", {})
	money = int(d.get("money", 0))
	flags = d.get("flags", {})
	relics = d.get("relics", [])
	curses = d.get("curses", [])
	dex_seen = d.get("dex_seen", {})
	dex_caught = d.get("dex_caught", {})
	play_time = float(d.get("play_time", 0.0))
	pollo_breakups = int(d.get("pollo_breakups", 0))
