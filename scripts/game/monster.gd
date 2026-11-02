class_name Monster
extends RefCounted
## One Puchamon you own or fight. Stats come from its species (data/species.json)
## and level, with the same formulas as the Flutter demo.

## Moves a species no longer learns, swapped when an old save is loaded.
const MOVE_SWAPS := {
	"cleo": {"splash_shot": "nile_paw", "glare": "meow"},
	"cleopatra": {"splash_shot": "nile_paw", "glare": "meow"},
}

var species_id := ""
var level := 1
var xp := 0
var hp := 0
var moves: Array = []
## "" or one of BattleEngine.STATUSES (sleep, burn, paralysis, poison).
var status := ""
var sleep_turns := 0
## Has its rare hidden trait instead of the normal one (mango verde con adobo,
## or born with it: HIDDEN_CHANCE for wild ones).
var hidden := false

const HIDDEN_CHANCE := 0.05
## Rare color (a different palette and a sparkle when it shows up).
var rare := false
const RARE_CHANCE := 0.02


static func create(id: String, lv: int) -> Monster:
	var m := Monster.new()
	m.species_id = id
	m.level = lv
	m.xp = xp_for_level(lv)
	m.moves = m.moves_at(lv)
	m.hp = m.max_hp()
	return m


static func xp_for_level(lv: int) -> int:
	return int(floor(lv * lv * lv * 4.0 / 5.0))


func data() -> Dictionary:
	return Data.species(species_id)


func display_name() -> String:
	return data().get("name", species_id)


func types() -> Array:
	return data().get("types", ["normal"])


## Trait id ("" if the species has none).
func trait_id() -> String:
	return data().get("hidden_trait" if hidden else "trait", "")


## The trait's effect (intimidate, regen, sturdy...), "" if none.
func trait_effect() -> String:
	return Data.trait_data(trait_id()).get("effect", "")


func _base(i: int) -> int:
	return int(data().get("base", [40, 40, 40, 40])[i])


func max_hp() -> int:
	return int(floor(_base(0) * level / 25.0)) + level + 12


func attack() -> int:
	return int(floor(_base(1) * level / 25.0)) + 6


func defense() -> int:
	return int(floor(_base(2) * level / 25.0)) + 6


func speed() -> int:
	return int(floor(_base(3) * level / 25.0)) + 6


func fainted() -> bool:
	return hp <= 0


func xp_fraction() -> float:
	var start := xp_for_level(level)
	var end := xp_for_level(level + 1)
	return clampf(float(xp - start) / (end - start), 0.0, 1.0)


func heal() -> void:
	hp = max_hp()
	status = ""
	sleep_turns = 0


## The last four moves known by a given level.
func moves_at(lv: int) -> Array:
	var known := []
	for entry in data().get("learnset", []):
		if int(entry[0]) <= lv and not entry[1] in known:
			known.append(entry[1])
	return known.slice(maxi(known.size() - 4, 0))


func moves_learned_at(lv: int) -> Array:
	var out := []
	for entry in data().get("learnset", []):
		if int(entry[0]) == lv:
			out.append(entry[1])
	return out


## Raises the level by one and keeps the missing HP the same.
func level_up() -> void:
	var old_max := max_hp()
	level += 1
	hp += max_hp() - old_max


func evolution() -> Dictionary:
	return data().get("evolves", {})


## Swaps the species and keeps the missing HP the same.
func evolve_into(id: String) -> void:
	var old_max := max_hp()
	species_id = id
	hp += max_hp() - old_max


func to_dict() -> Dictionary:
	return {"species": species_id, "level": level, "xp": xp, "hp": hp, "moves": moves,
			"status": status, "sleep_turns": sleep_turns, "hidden": hidden, "rare": rare}


static func from_dict(d: Dictionary) -> Monster:
	var m := Monster.new()
	m.species_id = d.get("species", "pelusin")
	m.level = int(d.get("level", 1))
	m.xp = int(d.get("xp", xp_for_level(m.level)))
	m.moves = d.get("moves", m.moves_at(m.level))
	var swaps: Dictionary = MOVE_SWAPS.get(m.species_id, {})
	m.moves = m.moves.map(func(mv): return swaps.get(mv, mv))
	m.hp = int(d.get("hp", m.max_hp()))
	m.status = d.get("status", "")
	m.sleep_turns = int(d.get("sleep_turns", 0))
	m.hidden = d.get("hidden", false)
	m.rare = d.get("rare", false)
	return m
