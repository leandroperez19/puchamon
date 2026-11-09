extends Node
## Static game data loaded from data/*.json: types, moves, species, trainers,
## encounter tables and blessings/curses. Read-only at runtime.

const CHARACTERS := {
	"crispo": {"name_key": "CHAR_CRISPO", "sprite": "res://assets/trainers/crispo_%s.png", "pet": "crisportuga"},
	"pollo": {"name_key": "CHAR_POLLO", "sprite": "res://assets/trainers/pollo_%s.png", "pet": "cleo"},
	"g8": {"name_key": "CHAR_G8", "sprite": "res://assets/trainers/g8_%s.png", "pet": "willy"},
	"liandro": {"name_key": "CHAR_LIANDRO", "sprite": "res://assets/trainers/liandro_%s.png", "pet": "gigi"},
}

## Who leads each town, in order: Avenida Unda, Bello Monte, El Progreso, G8
## Land. When you play a town's friend, their stand-in leads it instead.
const TOWN_LEADERS := ["ziuling", "pollo", "crispo", "g8"]
const STAND_INS := {"pollo": "ruben", "crispo": "manuel", "g8": "jorge"}

var types := {}
var moves := {}
var species_db := {}
var trainers := {}
var relics := {}
var traits := {}
var _rare_cache := {}


func _ready() -> void:
	types = _load_json("res://data/types.json")
	moves = _load_json("res://data/moves.json")
	species_db = _load_json("res://data/species.json")
	for key in species_db.keys().filter(func(k): return k.begins_with("_")):
		species_db.erase(key)
	trainers = _load_json("res://data/trainers.json")
	relics = _load_json("res://data/relics.json")
	traits = _load_json("res://data/traits.json")
	traits.erase("_comment")
	for key in relics.keys().filter(func(k): return k.begins_with("_")):
		relics.erase(key)


static func _load_json(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_error("Bad or missing data file: " + path)
	return {}


func leaders_for(player_id: String) -> Array:
	return TOWN_LEADERS.map(func(id): return STAND_INS.get(id, id) if id == player_id else id)


## Display name key for a leader (a friend, Ziu-Ling or a stand-in).
func leader_name_key(id: String) -> String:
	return CHARACTERS[id].name_key if CHARACTERS.has(id) else Dialog.NAME_KEYS.get(id, id)


## Walking texture for a character facing "down", "up", "left" or "right".
func character_texture(id: String, facing: String) -> Texture2D:
	return load(CHARACTERS[id].sprite % facing)


## 3x4 walk sheet made by tools/slice_sheet.gd, or null if not made yet.
func walk_sheet(id: String) -> Texture2D:
	var path := "res://assets/trainers/%s_walk.png" % id
	return load(path) if ResourceLoader.exists(path) else null


func species(id: String) -> Dictionary:
	return species_db.get(id, {})


func move(id: String) -> Dictionary:
	return moves.get(id, {})


func trait_data(id: String) -> Dictionary:
	return traits.get(id, {})


## Damage multiplier of an attack type against a (possibly dual-type) defender.
func effectiveness(attack: String, defender_types: Array) -> float:
	var mult := 1.0
	for t in defender_types:
		if t in types.super_effective.get(attack, []):
			mult *= 2.0
		elif t in types.not_very_effective.get(attack, []):
			mult *= 0.5
	return mult


func type_color(type: String) -> Color:
	return Color(types.colors.get(type, "#888888"))


## Battle sprite for a species ("front" or "back"), or a generated placeholder.
## Rare-color version of a creature sprite: the same picture with its hue
## turned by an amount that depends on the species. Cached.
func rare_texture(id: String, side: String) -> Texture2D:
	var key := id + "_" + side
	if _rare_cache.has(key):
		return _rare_cache[key]
	var img := creature_texture(id, side).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var shift := 0.3 + float(absi(hash(id)) % 40) / 100.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c.s > 0.12:
				img.set_pixel(x, y, Color.from_hsv(fposmod(c.h + shift, 1.0), c.s, c.v, c.a))
	var tex := ImageTexture.create_from_image(img)
	_rare_cache[key] = tex
	return tex


func creature_texture(id: String, side: String) -> Texture2D:
	var path := "res://assets/creatures/%s_%s.png" % [id, side]
	if ResourceLoader.exists(path):
		return load(path)
	return Placeholders.creature(id, species(id).get("types", ["normal"])[0], side == "back")


func leader_team(friend_id: String, tier: int) -> Array:
	var tiers: Array = trainers.leaders[friend_id].tiers
	return tiers[mini(tier, tiers.size() - 1)]


func random_encounter(table_id: String, rng: RandomNumberGenerator) -> Array:
	var table: Array = trainers.encounters.get(table_id, [])
	var total := 0
	for e in table:
		total += int(e.weight)
	var roll := rng.randi_range(1, maxi(total, 1))
	for e in table:
		roll -= int(e.weight)
		if roll <= 0:
			return [e.species, rng.randi_range(int(e.min), int(e.max))]
	return ["pelusin", 3]
