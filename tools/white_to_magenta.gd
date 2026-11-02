extends SceneTree
## For sprites drawn on a white background: crops a box and turns the white
## around the picture magenta (a flood fill from the box's edges, so white
## inside the outline stays), ready for slice_sheet.gd.
##
## Usage (from the project folder):
##   godot --headless --script tools/white_to_magenta.gd -- <sheet> <out.png> <x> <y> <w> <h>
## Add --all to turn every white pixel magenta (for dark creatures, where white
## gets trapped between wisps or fur).


func _init() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var all := "--all" in a
	a.erase("--all")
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
		if c.v < 0.8 or c.s > 0.15:
			continue
		img.set_pixelv(p, Color(1, 0, 1))
		if all:
			continue
		stack.append(p + Vector2i.LEFT)
		stack.append(p + Vector2i.RIGHT)
		stack.append(p + Vector2i.UP)
		stack.append(p + Vector2i.DOWN)
	img.save_png(a[1])
	quit()
