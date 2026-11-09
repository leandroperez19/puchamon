class_name Tiles
extends RefCounted
## Draws a text-grid map with the Ninja Adventure tileset (CC0, assets/tiles/pack).
## Maps (data/maps/*.json) use one character per cell; LEGEND says which ones
## block movement. Paths and water pick their edge pieces from their neighbors
## ("autotiling"). Big things (buildings, trees, the food cart) are "stamps":
## sprites listed in the map's "stamps" array, y-sorted with the characters so
## you can walk behind them.
## If the pack images are missing, a simple generated placeholder is used.

const SIZE := 16
const PACK := "res://assets/tiles/pack/"

## char: blocks movement
const LEGEND := {
	".": false,  # grass
	",": false,  # tall grass (wild encounters)
	"_": false,  # dirt path
	"P": false,  # plaza paving
	"F": false,  # flowers
	"~": true,   # water
	"r": true,   # rubble in the water (what's left of a bridge)
	"T": true,   # bush / hedge
	"#": true,   # under a building stamp
	"^": true,   # under a building stamp (old maps: roof)
	"D": false,  # door (a warp if the map defines one, else locked)
	"S": true,   # sign
	"B": true,   # statue
	"w": false,  # wooden floor
	"X": true,   # interior wall
	"C": true,   # counter
	"M": false,  # carpet
	"R": true,   # roadblock (rock)
	"A": true,   # under the food cart stamp
	"O": true,   # under an indoor furniture stamp (wooden floor)
}

## Atlas sources: id -> image file.
const SOURCES := {
	1: "TilesetFloor.png",
	2: "TilesetNature.png",
	3: "TilesetWater.png",
	4: "TilesetHouse.png",
	5: "TilesetElement.png",
	6: "TilesetInteriorFloor.png",
	7: "TilesetWallSimple.png",
}

## Stamps: [source, top-left tile in the atlas, size in tiles].
const STAMPS := {
	"house_orange": [4, Vector2i(0, 0), Vector2i(4, 3)],
	"house_beige": [4, Vector2i(4, 0), Vector2i(4, 3)],
	"house_red": [4, Vector2i(12, 0), Vector2i(4, 3)],
	"shop_blue": [4, Vector2i(16, 0), Vector2i(3, 3)],
	"tree": [2, Vector2i(0, 0), Vector2i(2, 2)],
	"pine": [2, Vector2i(2, 0), Vector2i(2, 2)],
	"cart": [5, Vector2i(0, 3), Vector2i(2, 2)],
	# A long board with papers on it, hung on an interior wall.
	"wall_board": [5, Vector2i(11, 1), Vector2i(4, 1)],
	"pc": [5, Vector2i(2, 6), Vector2i(1, 1)],
	# Two tiles tall, standing on their cell: drawn y-sorted so you can walk
	# behind their top.
	"statue": [4, Vector2i(7, 15), Vector2i(1, 2)],
	"sign": [5, Vector2i(6, 3), Vector2i(1, 2)],
}
## Buildings drawn just for this game: [image, size in tiles, pack stamp to use
## until the image exists].
const CUSTOM_STAMPS := {
	"licoreria": ["res://assets/buildings/licoreria.png", Vector2i(4, 4), "shop_blue"],
	"cdi": ["res://assets/buildings/cdi.png", Vector2i(5, 4), "shop_blue"],
	"burgen_kid": ["res://assets/buildings/burgen_kid.png", Vector2i(6, 4), "shop_blue"],
	"garzon": ["res://assets/buildings/garzon.png", Vector2i(5, 3), "shop_blue"],
	"skate_park": ["res://assets/buildings/skate_park.png", Vector2i(4, 3), "house_beige"],
	"templo_coromoto": ["res://assets/buildings/templo_coromoto.png", Vector2i(8, 7), "house_beige"],
	# Fe y Alegría (the school off El Progreso).
	"fya_porton": ["res://assets/buildings/fya_porton.png", Vector2i(4, 2), "house_beige"],
	"fya_frente": ["res://assets/buildings/fya_frente.png", Vector2i(16, 5), "house_beige"],
	"fya_busto": ["res://assets/buildings/fya_busto.png", Vector2i(2, 3), "statue"],
	"fya_biblioteca": ["res://assets/buildings/fya_biblioteca.png", Vector2i(6, 4), "house_beige"],
	"fya_cantina": ["res://assets/buildings/fya_cantina.png", Vector2i(9, 4), "shop_blue"],
	"fya_coordinacion": ["res://assets/buildings/fya_coordinacion.png", Vector2i(6, 3), "house_beige"],
	"fya_aulas": ["res://assets/buildings/fya_aulas.png", Vector2i(17, 4), "house_orange"],
	"fya_aulas_2": ["res://assets/buildings/fya_aulas_2.png", Vector2i(9, 4), "house_orange"],
	"fya_aulas_v": ["res://assets/buildings/fya_aulas_v.png", Vector2i(3, 8), "house_orange"],
	"fya_aulas_v_in": ["res://assets/buildings/fya_aulas_v_in.png", Vector2i(3, 8), "house_orange"],
	"fya_banos": ["res://assets/buildings/fya_banos.png", Vector2i(6, 3), "house_beige"],
	"fya_cancha": ["res://assets/buildings/fya_cancha.png", Vector2i(12, 6), "house_beige"],
	"fya_caney": ["res://assets/buildings/fya_caney.png", Vector2i(5, 4), "house_beige"],
	# G8 Land (San Cristóbal, Lomas del Viento, Chorro del Indio).
	"g8_quinta": ["res://assets/buildings/g8_quinta.png", Vector2i(6, 4), "house_beige"],
	"g8_estadio": ["res://assets/buildings/g8_estadio.png", Vector2i(12, 6), "house_beige"],
	"g8_redoma": ["res://assets/buildings/g8_redoma.png", Vector2i(4, 4), "statue"],
	"g8_centro_civico": ["res://assets/buildings/g8_centro_civico.png", Vector2i(8, 7), "house_beige"],
	"g8_iglesia": ["res://assets/buildings/g8_iglesia.png", Vector2i(6, 8), "house_beige"],
	"g8_farmatodo": ["res://assets/buildings/g8_farmatodo.png", Vector2i(6, 4), "shop_blue"],
	"g8_ucat_vieja": ["res://assets/buildings/g8_ucat_vieja.png", Vector2i(7, 5), "house_beige"],
	"g8_ucat_nueva": ["res://assets/buildings/g8_ucat_nueva.png", Vector2i(10, 5), "house_orange"],
	"g8_metropolitano": ["res://assets/buildings/g8_metropolitano.png", Vector2i(6, 3), "house_beige"],
	"g8_morrocoy": ["res://assets/buildings/g8_morrocoy.png", Vector2i(2, 2), "statue"],
	"g8_colector": ["res://assets/buildings/g8_colector.png", Vector2i(5, 2), "house_beige"],
	"g8_chorro": ["res://assets/buildings/g8_chorro.png", Vector2i(6, 6), "house_beige"],
	"g8_estatua": ["res://assets/buildings/g8_estatua.png", Vector2i(2, 3), "statue"],
	"g8_cadafe": ["res://assets/buildings/g8_cadafe.png", Vector2i(6, 4), "house_beige"],
	"g8_roca": ["res://assets/buildings/g8_roca.png", Vector2i(2, 2), "statue"],
}

const GRASS := [Vector2i(0, 12), Vector2i(0, 12), Vector2i(0, 12), Vector2i(0, 12),
		Vector2i(1, 12), Vector2i(2, 12), Vector2i(3, 12), Vector2i(2, 11)]
const FLOWERS := [Vector2i(0, 11), Vector2i(3, 11), Vector2i(6, 11), Vector2i(1, 11)]
const PLAZA := Vector2i(1, 1)       # interior floor sheet: stone bricks
const WOOD := Vector2i(12, 1)       # interior floor sheet: parquet
const CARPET := Vector2i(5, 1)      # interior floor sheet: patterned
const TALL_GRASS := Vector2i(7, 11)
const DIRT := Vector2i(1, 8)
const BUSH := Vector2i(1, 10)
const ROCK := Vector2i(6, 12)

static var _tileset: TileSet
static var _placeholder: TileSet


static func blocks(ch: String) -> bool:
	return LEGEND.get(ch, true)


static func has_pack() -> bool:
	return ResourceLoader.exists(PACK + "TilesetFloor.png")


static func tileset() -> TileSet:
	if _tileset:
		return _tileset
	_tileset = TileSet.new()
	_tileset.tile_size = Vector2i(SIZE, SIZE)
	for id in SOURCES:
		var source := TileSetAtlasSource.new()
		source.texture = load(PACK + SOURCES[id])
		source.texture_region_size = Vector2i(SIZE, SIZE)
		_tileset.add_source(source, id)
	return _tileset


## Puts a tile, creating the atlas entry the first time it's used.
static func _put(layer: TileMapLayer, cell: Vector2i, source_id: int, coords: Vector2i) -> void:
	var source := layer.tile_set.get_source(source_id) as TileSetAtlasSource
	if not source.has_tile(coords):
		source.create_tile(coords)
	layer.set_cell(cell, source_id, coords)


## Builds the map's tile layers and stamps. `ground` and `overlay` are empty
## TileMapLayers; stamps go into `entities` (the y-sorted node).
static func render(map: WorldMap, ground: TileMapLayer, overlay: TileMapLayer, entities: Node2D) -> void:
	if not has_pack():
		_render_placeholder(map, ground)
		return
	ground.tile_set = tileset()
	overlay.tile_set = tileset()
	var size := map.size_cells()
	var interior := map.rows.any(func(r): return "X" in r)
	# Caves (El Túnel): bare dirt everywhere instead of grass.
	var cave: bool = map.data.get("cave", false)
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			var ch := map.tile(c)
			var h := absi(hash(c))
			match ch:
				"_":
					_put(ground, c, 1, _edge_piece(map, c, ["_", "D", "R"], Vector2i(0, 7), true))
				"~", "r":
					_put(ground, c, 3, _edge_piece(map, c, ["~", "r"], Vector2i(0, 6), false))
				"P":
					_put(ground, c, 6, PLAZA)
				"B":
					_put(ground, c, 6, PLAZA)
					entities.add_child(stamp("statue", c + Vector2i.UP))
				"R":
					# Dirt under roadblocks across a road; grass under boulders
					# beside it or in a field.
					_put(ground, c, 1, Vector2i(1, 8) if _rock_on_road(map, c) or cave else GRASS[h % GRASS.size()])
					_put(overlay, c, 2, ROCK)
				"w", "C", "X", "O":
					_put(ground, c, 6, WOOD)
				"M":
					_put(ground, c, 6, CARPET)
				"D":
					if interior:
						_put(ground, c, 6, WOOD)
					else:
						_put(ground, c, 1, GRASS[0])
				_:
					_put(ground, c, 1, DIRT if cave else GRASS[h % GRASS.size()])
			match ch:
				",":
					_put(overlay, c, 2, TALL_GRASS)
				"F":
					_put(overlay, c, 2, FLOWERS[h % FLOWERS.size()])
				"T":
					_put(overlay, c, 2, BUSH)
				"r":
					_put(overlay, c, 2, ROCK)
				"S":
					entities.add_child(stamp("sign", c + Vector2i.UP))
				"X":
					_put(overlay, c, 7, _wall_piece(map, c))
				"C":
					_put(overlay, c, 5, _counter_piece(map, c))
	for s in map.data.get("stamps", []):
		entities.add_child(stamp(s.sprite, Vector2i(s.at[0], s.at[1])))


## Edge piece for a 3x3 "patch" autotile whose top-left is `origin`:
## origin+(0..2, 0..2) are the corners/edges/center. With `thin`, the sheet
## also has 1-wide pieces: a vertical strip at origin+(3, 0..2) and a
## horizontal one at origin+(0..2, 3), plus a single dot at origin+(3, 3).
static func _edge_piece(map: WorldMap, c: Vector2i, same: Array, origin: Vector2i, thin: bool) -> Vector2i:
	var size := map.size_cells()
	var is_same := func(p: Vector2i) -> bool:
		# Off the map counts as more of the same, so exits run off-screen.
		if p.x < 0 or p.y < 0 or p.x >= size.x or p.y >= size.y:
			return true
		var t := map.tile(p)
		if t == "R" and "R" in same:
			return _rock_on_road(map, p)
		return t in same
	var top: bool = not is_same.call(c + Vector2i.UP)
	var bottom: bool = not is_same.call(c + Vector2i.DOWN)
	var left: bool = not is_same.call(c + Vector2i.LEFT)
	var right: bool = not is_same.call(c + Vector2i.RIGHT)
	if thin:
		if left and right and top and bottom:
			return origin + Vector2i(3, 3)
		if left and right:
			return origin + Vector2i(3, 0 if top else (2 if bottom else 1))
		if top and bottom:
			return origin + Vector2i(0 if left else (2 if right else 1), 3)
	var col := 0 if left else (2 if right else 1)
	var row := 0 if top else (2 if bottom else 1)
	return origin + Vector2i(col, row)


## A rock that blocks a road: the road (or the map's edge, for a closed exit)
## goes on from both of its sides, across or along. A rock that only touches
## the road is a boulder beside it.
static func _rock_on_road(map: WorldMap, c: Vector2i) -> bool:
	var size := map.size_cells()
	var road := func(p: Vector2i) -> bool:
		if p.x < 0 or p.y < 0 or p.x >= size.x or p.y >= size.y:
			return true
		return map.tile(p) in ["_", "D", "P"]
	var touches: bool = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(
			func(d: Vector2i) -> bool: return map.tile(c + d) in ["_", "D", "P"])
	return touches and ((road.call(c + Vector2i.UP) and road.call(c + Vector2i.DOWN))
			or (road.call(c + Vector2i.LEFT) and road.call(c + Vector2i.RIGHT)))


## Room walls (interior maps are rectangles framed by X).
static func _wall_piece(map: WorldMap, c: Vector2i) -> Vector2i:
	var size := map.size_cells()
	var col := 0 if c.x == 0 else (4 if c.x == size.x - 1 else 1)
	var row := 0 if c.y == 0 else (4 if c.y == size.y - 1 else 1)
	return Vector2i(col, row)


static func _counter_piece(map: WorldMap, c: Vector2i) -> Vector2i:
	var left := map.tile(c + Vector2i.LEFT) == "C"
	var right := map.tile(c + Vector2i.RIGHT) == "C"
	if left and right:
		return Vector2i(3, 10)
	return Vector2i(2, 10) if right else Vector2i(4, 10)


## A building/tree sprite whose bottom edge sits on the bottom of its cells, so
## y-sorting puts you in front when you stand below it.
static func stamp(id: String, at: Vector2i) -> Node2D:
	var custom: Array = CUSTOM_STAMPS.get(id, [])
	if not custom.is_empty() and not ResourceLoader.exists(custom[0]):
		return stamp(custom[2], at)
	var size: Vector2i = custom[1] if custom else STAMPS[id][2]
	var holder := Node2D.new()
	holder.position = Vector2(at.x * SIZE, (at.y + size.y) * SIZE - 1)
	var s := Sprite2D.new()
	if custom:
		# Scaled to fit its cells, whatever size the image was drawn at.
		s.texture = load(custom[0])
		s.scale = Vector2(size * SIZE) / s.texture.get_size()
	else:
		var def: Array = STAMPS[id]
		s.texture = load(PACK + SOURCES[def[0]])
		s.region_enabled = true
		s.region_rect = Rect2(def[1] * SIZE, size * SIZE)
	s.centered = false
	s.position = Vector2(0, -size.y * SIZE + 1)
	holder.add_child(s)
	holder.name = "Stamp_" + id
	return holder


# ---------------------------------------------------------------- fallback

const _PLACEHOLDER_COLORS := {
	".": "6a994e", ",": "386641", "_": "d4a373", "P": "ced4da", "F": "6a994e", "~": "4fc3f7", "r": "6c757d",
	"T": "2d6a4f", "#": "e9c46a", "^": "bc4749", "D": "6f4518", "S": "b08968", "B": "adb5bd",
	"w": "ddb892", "O": "ddb892", "X": "f1faee", "C": "ff8fab", "M": "d62828", "R": "f77f00", "A": "ffd166",
}


static func _render_placeholder(map: WorldMap, ground: TileMapLayer) -> void:
	if _placeholder == null:
		var keys := _PLACEHOLDER_COLORS.keys()
		var img := Image.create(SIZE * keys.size(), SIZE, false, Image.FORMAT_RGBA8)
		for i in keys.size():
			img.fill_rect(Rect2i(i * SIZE, 0, SIZE, SIZE), Color(_PLACEHOLDER_COLORS[keys[i]]))
		var source := TileSetAtlasSource.new()
		source.texture = ImageTexture.create_from_image(img)
		source.texture_region_size = Vector2i(SIZE, SIZE)
		for i in keys.size():
			source.create_tile(Vector2i(i, 0))
		_placeholder = TileSet.new()
		_placeholder.tile_size = Vector2i(SIZE, SIZE)
		_placeholder.add_source(source, 0)
	ground.tile_set = _placeholder
	var keys := _PLACEHOLDER_COLORS.keys()
	for y in map.rows.size():
		for x in map.rows[y].length():
			ground.set_cell(Vector2i(x, y), 0, Vector2i(maxi(keys.find(map.rows[y][x]), 0), 0))
