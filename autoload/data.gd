extends Node
## Static game data: species, moves, items, trainers, relics.
## M0: only the playable characters. Species/moves arrive as .tres in M1.

const CHARACTERS := {
	"crispo": {"name_key": "CHAR_CRISPO", "sprite": "res://assets/trainers/crispo_%s.png", "pet": "crisportuga"},
	"pollo": {"name_key": "CHAR_POLLO", "sprite": "res://assets/trainers/pollo_%s.png", "pet": "cleo"},
	"g8": {"name_key": "CHAR_G8", "sprite": "res://assets/trainers/g8_%s.png", "pet": "perro_gei"},
	"liandro": {"name_key": "CHAR_LIANDRO", "sprite": "res://assets/trainers/liandro_%s.png", "pet": "gigi"},
}

## Town leader order, easiest to hardest. The player's own character is skipped.
const LEADER_ORDER := ["pollo", "g8", "crispo", "liandro"]


func leaders_for(player_id: String) -> Array:
	return LEADER_ORDER.filter(func(id): return id != player_id)


## Walking texture for a character facing "down", "up", "left" or "right".
func character_texture(id: String, facing: String) -> Texture2D:
	return load(CHARACTERS[id].sprite % facing)


## 3x4 walk sheet made by tools/slice_sheet.gd, or null if not made yet.
func walk_sheet(id: String) -> Texture2D:
	var path := "res://assets/trainers/%s_walk.png" % id
	return load(path) if ResourceLoader.exists(path) else null
