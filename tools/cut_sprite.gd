extends SceneTree
## Cuts one picture out of a ChatGPT sheet: keys out the magenta background,
## removes the purple fringe, and trims to the picture. Keeps full resolution
## (portraits and battle images are shown scaled down, not on the tile grid).
##
## Usage (from the project folder):
##   godot --headless --script tools/cut_sprite.gd -- <sheet> <out.png> <x> <y> <w> <h>
## The rectangle is a rough area in the sheet that holds just that picture.
## Add --strict to key out only near-pure magenta (for pink/violet details).


func _init() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var strict := "--strict" in a
	a.erase("--strict")
	if a.size() < 6:
		printerr("usage: -- <sheet> <out.png> <x> <y> <w> <h>")
		quit(1)
		return
	var src := Image.load_from_file(a[0])
	src.convert(Image.FORMAT_RGBA8)
	var r := Rect2i(int(a[2]), int(a[3]), int(a[4]), int(a[5])).intersection(Rect2i(Vector2i.ZERO, src.get_size()))
	var img := src.get_region(r)
	var lo := img.get_size()
	var hi := Vector2i.ZERO
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var bg := (c.r > 0.85 and c.b > 0.85 and c.g < 0.2) if strict else (c.r > 0.55 and c.b > 0.55 and c.g < 0.45)
			if bg:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x + 1), maxi(hi.y, y + 1))
	# Purple fringe on pixels next to the removed background.
	var fixes := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x < 0 or n.y < 0 or n.x >= img.get_width() or n.y >= img.get_height() or img.get_pixelv(n).a < 0.5:
					var spill := minf(c.r, c.b) - c.g
					if spill > 0.03:
						fixes[Vector2i(x, y)] = Color(c.r - spill, c.g, c.b - spill, 1.0)
					break
	for p in fixes:
		img.set_pixelv(p, fixes[p])
	var out := img.get_region(Rect2i(lo, hi - lo))
	out.save_png(a[1])
	print("Saved %s (%dx%d)" % [a[1], out.get_width(), out.get_height()])
	quit()
