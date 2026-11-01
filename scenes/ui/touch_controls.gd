extends CanvasLayer
## On-screen D-pad + A/B + menu button for phones. Each button presses a normal
## input action, so the game never cares whether input came from touch or keys.
## Only shown on touchscreens, and only while you can walk around (dialogs and
## battles are driven by tapping their own buttons and text).

const PAD_CENTER := Vector2(56, 214)
const PAD_GAP := 22.0
const BUTTON_RADIUS := 13
const A_POS := Vector2(444, 206)
const B_POS := Vector2(414, 230)
const MENU_POS := Vector2(460, 18)

@export var force_visible := false

var _touch := false


func _ready() -> void:
	layer = 50
	_touch = force_visible or DisplayServer.is_touchscreen_available()
	visible = _touch
	var arrow := _circle_texture(BUTTON_RADIUS, Color(1, 1, 1, 0.35))
	_add_button("move_up", PAD_CENTER + Vector2(0, -PAD_GAP), arrow, "▲")
	_add_button("move_down", PAD_CENTER + Vector2(0, PAD_GAP), arrow, "▼")
	_add_button("move_left", PAD_CENTER + Vector2(-PAD_GAP, 0), arrow, "◀")
	_add_button("move_right", PAD_CENTER + Vector2(PAD_GAP, 0), arrow, "▶")
	_add_button("accept", A_POS, _circle_texture(BUTTON_RADIUS, Color(0.94, 0.3, 0.3, 0.55)), "A")
	_add_button("cancel", B_POS, _circle_texture(BUTTON_RADIUS, Color(0.3, 0.5, 0.94, 0.55)), "B")
	_add_button("menu", MENU_POS, _circle_texture(BUTTON_RADIUS, Color(1, 1, 1, 0.35)), "≡")


func _process(_delta: float) -> void:
	visible = _touch and not Dialog.active and get_tree().get_nodes_in_group("battle").is_empty()


func _add_button(action: String, center: Vector2, tex: Texture2D, text: String) -> void:
	var b := TouchScreenButton.new()
	b.texture_normal = tex
	b.action = action
	b.passby_press = action.begins_with("move_")
	b.position = center - Vector2(BUTTON_RADIUS, BUTTON_RADIUS)
	var label := Label.new()
	label.text = text
	label.size = Vector2(BUTTON_RADIUS * 2, BUTTON_RADIUS * 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 10)
	b.add_child(label)
	add_child(b)


static func _circle_texture(radius: int, color: Color) -> Texture2D:
	var size := radius * 2
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(radius - 0.5, radius - 0.5)
	for y in size:
		for x in size:
			if Vector2(x, y).distance_to(c) <= radius - 0.5:
				img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)
