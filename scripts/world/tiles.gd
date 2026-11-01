class_name Tiles
extends RefCounted
## Placeholder tileset, drawn in code: one 16x16 tile per map character.
## Maps are text grids (data/maps/*.json) using these characters. When real
## tile art arrives (Ninja Adventure pack or ChatGPT tiles), only this file
## changes: point each character at a cell of the real atlas.

const SIZE := 16
## char: [atlas index, blocks movement]
const LEGEND := {
	".": [0, false],  # grass
	",": [1, false],  # tall grass (wild encounters)
	"_": [2, false],  # dirt path
	"P": [3, false],  # plaza paving
	"F": [4, false],  # flowers
	"~": [5, true],   # water
	"T": [6, true],   # tree
	"#": [7, true],   # house wall
	"^": [8, true],   # roof
	"D": [9, false],  # door (a warp if the map defines one, else locked)
	"S": [10, true],  # sign
	"B": [11, true],  # statue / bust
	"w": [12, false], # wooden floor
	"X": [13, true],  # interior wall
	"C": [14, true],  # counter
	"M": [15, false], # carpet
	"R": [16, true],  # roadblock cone
	"A": [17, true],  # arepa stand
}

static var _tileset: TileSet


static func blocks(ch: String) -> bool:
	return LEGEND.get(ch, [0, true])[1]


static func atlas_coords(ch: String) -> Vector2i:
	return Vector2i(LEGEND.get(ch, [0])[0], 0)


static func tileset() -> TileSet:
	if _tileset:
		return _tileset
	var img := Image.create(SIZE * LEGEND.size(), SIZE, false, Image.FORMAT_RGBA8)
	for ch in LEGEND:
		_draw_tile(img, LEGEND[ch][0], ch)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(SIZE, SIZE)
	for i in LEGEND.size():
		source.create_tile(Vector2i(i, 0))
	_tileset = TileSet.new()
	_tileset.tile_size = Vector2i(SIZE, SIZE)
	_tileset.add_source(source, 0)
	return _tileset


static func _draw_tile(img: Image, index: int, ch: String) -> void:
	var o := Vector2i(index * SIZE, 0)
	var grass := Color("6a994e")
	var rect := func(x: int, y: int, w: int, h: int, c: Color) -> void:
		img.fill_rect(Rect2i(o.x + x, o.y + y, w, h), c)
	var px := func(x: int, y: int, c: Color) -> void:
		img.set_pixel(o.x + x, o.y + y, c)
	match ch:
		".":
			rect.call(0, 0, 16, 16, grass)
			for p in [Vector2i(3, 4), Vector2i(11, 2), Vector2i(7, 10), Vector2i(13, 13), Vector2i(2, 13)]:
				px.call(p.x, p.y, grass.lightened(0.15))
				px.call(p.x + 1, p.y - 1, grass.lightened(0.15))
		",":
			rect.call(0, 0, 16, 16, grass.darkened(0.1))
			for x in range(1, 16, 4):
				for y in [5, 13]:
					for i in 4:
						px.call(x + i / 2, y - i, Color("386641"))
						px.call(x + 2 - i / 2, y - i, Color("4f772d"))
		"_":
			rect.call(0, 0, 16, 16, Color("d4a373"))
			for p in [Vector2i(4, 3), Vector2i(12, 9), Vector2i(6, 13)]:
				px.call(p.x, p.y, Color("b08968"))
		"P":
			rect.call(0, 0, 16, 16, Color("ced4da"))
			rect.call(0, 7, 16, 1, Color("adb5bd"))
			rect.call(7, 0, 1, 7, Color("adb5bd"))
			rect.call(15, 8, 1, 8, Color("adb5bd"))
		"F":
			rect.call(0, 0, 16, 16, grass)
			for p in [Vector2i(3, 3), Vector2i(11, 5), Vector2i(6, 11), Vector2i(13, 12)]:
				rect.call(p.x - 1, p.y, 3, 1, Color("ef476f"))
				rect.call(p.x, p.y - 1, 1, 3, Color("ef476f"))
				px.call(p.x, p.y, Color("ffd166"))
		"~":
			rect.call(0, 0, 16, 16, Color("4fc3f7"))
			rect.call(2, 4, 5, 1, Color("b3e5fc"))
			rect.call(9, 11, 5, 1, Color("b3e5fc"))
		"T":
			rect.call(0, 0, 16, 16, grass)
			rect.call(6, 11, 4, 5, Color("7f5539"))
			rect.call(2, 1, 12, 11, Color("2d6a4f"))
			rect.call(1, 3, 14, 7, Color("2d6a4f"))
			rect.call(4, 2, 4, 3, Color("40916c"))
		"#":
			rect.call(0, 0, 16, 16, Color("e9c46a"))
			rect.call(0, 15, 16, 1, Color("bc6c25"))
			rect.call(3, 4, 4, 4, Color("90e0ef"))
			rect.call(10, 4, 4, 4, Color("90e0ef"))
		"^":
			rect.call(0, 0, 16, 16, Color("bc4749"))
			for y in range(1, 16, 4):
				rect.call(0, y, 16, 1, Color("8d2f30"))
		"D":
			rect.call(0, 0, 16, 16, Color("e9c46a"))
			rect.call(3, 2, 10, 14, Color("6f4518"))
			px.call(10, 9, Color("ffd166"))
		"S":
			rect.call(0, 0, 16, 16, grass)
			rect.call(7, 9, 2, 7, Color("7f5539"))
			rect.call(2, 2, 12, 8, Color("b08968"))
			rect.call(4, 4, 8, 1, Color("6f4518"))
			rect.call(4, 6, 6, 1, Color("6f4518"))
		"B":
			rect.call(0, 0, 16, 16, Color("ced4da"))
			rect.call(3, 10, 10, 6, Color("6c757d"))
			rect.call(5, 5, 6, 6, Color("adb5bd"))
			rect.call(6, 1, 4, 5, Color("adb5bd"))
		"w":
			rect.call(0, 0, 16, 16, Color("ddb892"))
			rect.call(0, 7, 16, 1, Color("b08968"))
			rect.call(0, 15, 16, 1, Color("b08968"))
		"X":
			rect.call(0, 0, 16, 16, Color("f1faee"))
			rect.call(0, 12, 16, 4, Color("a8dadc"))
		"C":
			rect.call(0, 0, 16, 16, Color("ddb892"))
			rect.call(0, 3, 16, 10, Color("ff8fab"))
			rect.call(0, 3, 16, 2, Color("ffc2d1"))
		"M":
			rect.call(0, 0, 16, 16, Color("e63946"))
			rect.call(1, 1, 14, 14, Color("d62828"))
		"R":
			rect.call(0, 0, 16, 16, Color("d4a373"))
			rect.call(4, 12, 8, 3, Color("f77f00"))
			rect.call(6, 3, 4, 9, Color("f77f00"))
			rect.call(6, 6, 4, 2, Color("ffffff"))
		"A":
			rect.call(0, 0, 16, 16, grass)
			rect.call(1, 6, 14, 9, Color("bc6c25"))
			rect.call(0, 1, 16, 5, Color("ffd166"))
			rect.call(0, 1, 16, 1, Color("ef476f"))
			rect.call(5, 8, 6, 3, Color("fefae0"))
