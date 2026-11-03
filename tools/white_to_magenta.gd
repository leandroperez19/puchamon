extends SceneTree
## For sprites drawn on a white background: crops a box and turns the white
## around the picture magenta (a flood fill from the box's edges, so white
## inside the outline stays), ready for slice_sheet.gd.
##
## Usage (from the project folder):
##   godot --headless --script tools/white_to_magenta.gd -- <sheet> <out.png> <x> <y> <w> <h>
## Small white patches the fill can't reach (background trapped between legs)
## are cleared too; big ones (wings, white fur) stay. Add --keep-pockets for
## creatures with small white parts of their own (claws, stripes).
## Add --all to turn every white pixel magenta (for dark creatures, where white
## gets trapped between wisps or fur).

## White patches up to this many pixels are trapped background, not the creature.
const POCKET_MAX := 600


func _init() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var all := "--all" in a
	var keep_pockets := "--keep-pockets" in a
	a.erase("--all")
	a.erase("--keep-pockets")
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	img = img.get_region(Rect2i(int(a[2]), int(a[3]), int(a[4]), int(a[5])).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	if all:
		for y in h:
			for x in w:
				stack.append(Vector2i(x, y))
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or seen[p.y * w + p.x]:
			continue
		seen[p.y * w + p.x] = 1
		var c := img.get_pixelv(p)
		if not _whitish(c):
			continue
		img.set_pixelv(p, Color(1, 0, 1))
		if all:
			continue
		stack.append(p + Vector2i.LEFT)
		stack.append(p + Vector2i.RIGHT)
		stack.append(p + Vector2i.UP)
		stack.append(p + Vector2i.DOWN)
	if not keep_pockets:
		_clear_pockets(img)
	img.save_png(a[1])
	quit()


static func _whitish(c: Color) -> bool:
	return c.v >= 0.8 and c.s <= 0.15


static func _clear_pockets(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	for y in h:
		for x in w:
			if seen[y * w + x] or not _whitish(img.get_pixel(x, y)):
				continue
			# Collect this white patch.
			var patch: Array[Vector2i] = []
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				patch.append(p)
				for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q: Vector2i = p + d
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and not seen[q.y * w + q.x] 							and _whitish(img.get_pixelv(q)):
						seen[q.y * w + q.x] = 1
						stack.append(q)
			if patch.size() <= POCKET_MAX:
				for p in patch:
					img.set_pixelv(p, Color(1, 0, 1))
