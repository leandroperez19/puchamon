class_name Placeholders
extends RefCounted
## Generated stand-in art for anything that doesn't have a real sprite yet:
## creatures (a type-colored blob with eyes) and NPCs (a simple figure).
## Real PNGs in assets/ always win; these only fill the gaps.

static var _cache := {}


static func creature(id: String, type: String, back: bool) -> Texture2D:
	var key := "c:%s:%s" % [id, back]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	var body := Data.type_color(type)
	var dark := body.darkened(0.55)
	# A seed per species so each placeholder has its own shape.
	var h := absi(hash(id))
	var rx := 26 + h % 10
	var ry := 22 + (h >> 4) % 10
	var center := Vector2(48, 96 - ry - 4)
	for y in 96:
		for x in 96:
			var d := Vector2((x - center.x) / rx, (y - center.y) / ry).length()
			if d <= 1.0:
				img.set_pixel(x, y, body.lightened(0.25) if y > center.y + ry * 0.3 and not back else body)
			elif d <= 1.0 + 2.0 / rx:
				img.set_pixel(x, y, dark)
	# Ears.
	for side in [-1, 1]:
		for i in 10:
			for j in range(-4 + i / 3, 5 - i / 3):
				img.set_pixel(int(center.x + side * rx * 0.55 + j), int(center.y - ry - i + 2), dark if i > 7 else body)
	if not back:
		for side in [-1, 1]:
			var e := Vector2i(int(center.x + side * rx * 0.35), int(center.y - ry * 0.25))
			img.fill_rect(Rect2i(e.x - 2, e.y - 3, 5, 7), Color.BLACK)
			img.set_pixel(e.x - 1, e.y - 2, Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## A 3x4 walk sheet (24x32 cells) of a simple figure, same layout as real sheets.
static func person(color: Color, hair: Color) -> Texture2D:
	var key := "p:%s:%s" % [color.to_html(), hair.to_html()]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(72, 128, false, Image.FORMAT_RGBA8)
	var skin := Color("e8b48a")
	var outline := Color("1d1d1d")
	for row in 4:
		for col in 3:
			var o := Vector2i(col * 24, row * 32)
			var step := 0 if col == 1 else (1 if col == 0 else -1)
			img.fill_rect(Rect2i(o.x + 6, o.y + 3, 12, 12), outline)
			img.fill_rect(Rect2i(o.x + 7, o.y + 4, 10, 10), skin)
			img.fill_rect(Rect2i(o.x + 7, o.y + 3, 10, 4 if row != 3 else 10), hair)
			img.fill_rect(Rect2i(o.x + 5, o.y + 15, 14, 11), outline)
			img.fill_rect(Rect2i(o.x + 6, o.y + 16, 12, 9), color)
			img.fill_rect(Rect2i(o.x + 7 + step, o.y + 26, 4, 5), outline)
			img.fill_rect(Rect2i(o.x + 13 - step, o.y + 26, 4, 5), outline)
			if row == 0:
				img.fill_rect(Rect2i(o.x + 9, o.y + 8, 2, 2), outline)
				img.fill_rect(Rect2i(o.x + 13, o.y + 8, 2, 2), outline)
			elif row == 1:
				img.fill_rect(Rect2i(o.x + 8, o.y + 8, 2, 2), outline)
			elif row == 2:
				img.fill_rect(Rect2i(o.x + 14, o.y + 8, 2, 2), outline)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
