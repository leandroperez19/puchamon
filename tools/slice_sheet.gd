extends SceneTree
## Cleans up a ChatGPT pixel-art sheet and turns it into a game-ready sprite sheet.
##
## Usage (from the project folder):
##   godot --headless --script tools/slice_sheet.gd -- <input> <output.png> [cols rows cell_w cell_h max_h]
## Defaults: 3 cols x 4 rows (walk sheet: down, left, right, up), 32x48 cells,
## max_h 0 = keep the AI's native pixel size; otherwise shrink so the tallest
## frame is max_h pixels.
## Walk sheets for the game use: 3 4 24 32 32 (24x32 cells, 32 px tall).
## Optional last arg mirror_rows, e.g. "0,3": in those rows the last column is
## replaced by a mirrored copy of the first, for when the AI drew both front/back
## steps with the same leg.
## Add --strict anywhere to key out only near-pure magenta, for sprites with
## purple/violet parts (ghost wisps) that the normal key would erase.
## Add --px=N to set the AI's big-pixel size by hand when the detection picks a
## multiple of it (the frames come out too small).
##
## Steps: key out the magenta background, find each frame, detect the size of the
## AI's "big pixels", sample one color per big pixel, then place every frame in a
## fixed cell with the feet on the bottom and the head centered (so walking
## doesn't wobble).

const ALPHA_CUTOFF := 0.5

static var strict := false


func _init() -> void:
	var args := Array(OS.get_cmdline_user_args())
	strict = "--strict" in args
	args.erase("--strict")
	var px_override := 0.0
	for arg in args.duplicate():
		if String(arg).begins_with("--px="):
			px_override = float(String(arg).substr(5))
			args.erase(arg)
	if args.size() < 2:
		printerr("usage: -- <input> <output.png> [cols rows cell_w cell_h max_h]")
		quit(1)
		return
	var cols := int(args[2]) if args.size() > 2 else 3
	var rows := int(args[3]) if args.size() > 3 else 4
	var cell := Vector2i(int(args[4]) if args.size() > 4 else 32, int(args[5]) if args.size() > 5 else 48)
	var max_h := int(args[6]) if args.size() > 6 else 0
	var mirror_rows := []
	if args.size() > 7:
		for r in args[7].split(","):
			mirror_rows.append(int(r))

	var src := Image.load_from_file(args[0])
	src.convert(Image.FORMAT_RGBA8)
	var mask := _background_mask(src)
	var col_bands := _bands(_projection(mask, src.get_size(), true), cols)
	var row_bands := _bands(_projection(mask, src.get_size(), false), rows)
	if col_bands.size() != cols or row_bands.size() != rows:
		printerr("Expected %dx%d frames, found %dx%d. Is the background solid magenta with gaps between frames?"
				% [cols, rows, col_bands.size(), row_bands.size()])
		quit(1)
		return

	var rects := []
	var tallest := 0
	var widest := 0
	for r in rows:
		for c in cols:
			var rect := Rect2i(col_bands[c][0], row_bands[r][0],
					col_bands[c][1] - col_bands[c][0], row_bands[r][1] - row_bands[r][0])
			rect = _tight_bbox(mask, src.get_width(), rect)
			rects.append(rect)
			tallest = maxi(tallest, rect.size.y)
			widest = maxi(widest, rect.size.x)

	var px := px_override if px_override > 0.0 else _detect_pixel_size(src, mask)
	print("Big-pixel size: %.2f source px" % px)
	if max_h > 0 and tallest / px > max_h:
		px = float(tallest) / max_h
		print("Shrinking to %d px tall (%.2f source px per pixel)" % [max_h, px])
	# Wide subjects (a lying dog) must also fit the cell width.
	if max_h > 0 and widest / px > cell.x:
		px = float(widest) / cell.x
		print("Shrinking to %d px wide (%.2f source px per pixel)" % [cell.x, px])

	var out := Image.create(cols * cell.x, rows * cell.y, false, Image.FORMAT_RGBA8)
	for r in rows:
		for c in cols:
			var frame: Image
			if c == cols - 1 and r in mirror_rows:
				frame = _downsample(src, mask, rects[r * cols], px)
				frame.flip_x()
			else:
				frame = _downsample(src, mask, rects[r * cols + c], px)
			var size := frame.get_size()
			if size.x > cell.x or size.y > cell.y:
				printerr("Frame %d,%d is %dx%d, bigger than the %dx%d cell." % [c, r, size.x, size.y, cell.x, cell.y])
			# Walk cycles center on the head so they don't wobble; a single sprite
			# (a creature) centers on its whole body.
			var head_x := _head_center_x(frame) if cols * rows > 1 else size.x / 2
			var dst := Vector2i(cell.x / 2 - head_x, cell.y - size.y)
			out.blend_rect(frame, Rect2i(Vector2i.ZERO, size), Vector2i(c * cell.x, r * cell.y) + dst)
			print("frame %d,%d -> %dx%d" % [c, r, size.x, size.y])
	out.save_png(args[1])
	print("Saved ", args[1])
	quit()


static func _is_bg(c: Color) -> bool:
	if strict:
		return c.r > 0.85 and c.b > 0.85 and c.g < 0.2
	# Magenta and the pinkish anti-aliased fringe around it.
	return c.r > 0.55 and c.b > 0.55 and c.g < 0.45


static func _background_mask(img: Image) -> PackedByteArray:
	var w := img.get_width()
	var mask := PackedByteArray()
	mask.resize(w * img.get_height())
	for y in img.get_height():
		for x in w:
			mask[y * w + x] = 0 if _is_bg(img.get_pixel(x, y)) else 1
	return mask


static func _projection(mask: PackedByteArray, size: Vector2i, by_column: bool) -> PackedInt32Array:
	var p := PackedInt32Array()
	p.resize(size.x if by_column else size.y)
	for y in size.y:
		for x in size.x:
			if mask[y * size.x + x]:
				p[x if by_column else y] += 1
	return p


## Splits a projection into the `want` widest runs of content.
static func _bands(p: PackedInt32Array, want: int) -> Array:
	var bands := []
	var start := -1
	for i in p.size() + 1:
		var filled := i < p.size() and p[i] > 2
		if filled and start < 0:
			start = i
		elif not filled and start >= 0:
			bands.append([start, i])
			start = -1
	bands.sort_custom(func(a, b): return (a[1] - a[0]) > (b[1] - b[0]))
	bands = bands.slice(0, want)
	bands.sort_custom(func(a, b): return a[0] < b[0])
	return bands


static func _tight_bbox(mask: PackedByteArray, w: int, r: Rect2i) -> Rect2i:
	var lo := r.end
	var hi := r.position
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if mask[y * w + x]:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x + 1), maxi(hi.y, y + 1))
	return Rect2i(lo, hi - lo)


## Finds the AI's "big pixel" size: the step at which color edges line up best.
static func _detect_pixel_size(img: Image, mask: PackedByteArray) -> float:
	var w := img.get_width()
	var edges := []
	for y in range(0, img.get_height(), 3):
		for x in range(1, w):
			if mask[y * w + x] != mask[y * w + x - 1]:
				edges.append(x)
	var best := 8.0
	var best_score := -1.0
	var step := 4.0
	while step <= 16.0:
		# Score how tightly edge positions cluster on a grid of this step.
		var sx := 0.0
		var sy := 0.0
		for e in edges:
			var a: float = TAU * float(e) / step
			sx += cos(a)
			sy += sin(a)
		var score: float = sqrt(sx * sx + sy * sy) / maxi(edges.size(), 1)
		# Prefer larger steps when scores tie (a 4 px grid also fits an 8 px one).
		if score > best_score * 1.02:
			best_score = score
			best = step
		step += 0.05
	return best


static func _downsample(img: Image, mask: PackedByteArray, r: Rect2i, px: float) -> Image:
	var w := img.get_width()
	var size := Vector2i(roundi(r.size.x / px), roundi(r.size.y / px))
	var out := Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
	var margin := px * 0.25
	for oy in size.y:
		for ox in size.x:
			var x0 := r.position.x + ox * px
			var y0 := r.position.y + oy * px
			# Group the block's pixels into rough color buckets and keep the biggest
			# bucket's average. Plain averaging blurs dark outlines into skin and
			# hair; this keeps eyes and outlines sharp when shrinking.
			var buckets := {}
			var solid := 0
			var total := 0
			for y in range(int(y0 + margin), int(y0 + px - margin) + 1):
				for x in range(int(x0 + margin), int(x0 + px - margin) + 1):
					if x >= r.end.x or y >= r.end.y:
						continue
					total += 1
					if mask[y * w + x]:
						solid += 1
						var p := img.get_pixel(x, y)
						var key := Vector3i(roundi(p.r * 5), roundi(p.g * 5), roundi(p.b * 5))
						if not buckets.has(key):
							buckets[key] = [Color(0, 0, 0, 0), 0]
						buckets[key][0] += p
						buckets[key][1] += 1
			if total > 0 and float(solid) / total >= ALPHA_CUTOFF:
				var best: Array = buckets.values().reduce(func(a, b): return b if b[1] > a[1] else a)
				var c: Color = best[0] / best[1]
				out.set_pixel(ox, oy, Color(c.r, c.g, c.b, 1.0))
	_despill_edges(out)
	return out


## Removes the purple tint that magenta leaves on outline pixels. Only touches
## pixels next to transparency, so purple clothes in the middle stay purple.
static func _despill_edges(img: Image) -> void:
	var size := img.get_size()
	var fixes := {}
	for y in size.y:
		for x in size.x:
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var edge := false
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y or img.get_pixelv(n).a < 0.5:
					edge = true
					break
			var spill := minf(c.r, c.b) - c.g
			if edge and spill > 0.03:
				fixes[Vector2i(x, y)] = Color(c.r - spill, c.g, c.b - spill, 1.0)
	for p in fixes:
		img.set_pixelv(p, fixes[p])


## Horizontal center of the top third (the head), which stays put while legs move.
static func _head_center_x(frame: Image) -> int:
	var lo := frame.get_width()
	var hi := 0
	for y in frame.get_height() / 3:
		for x in frame.get_width():
			if frame.get_pixel(x, y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x + 1)
	return (lo + hi) / 2 if hi > lo else frame.get_width() / 2
