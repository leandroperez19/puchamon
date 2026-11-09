extends CanvasLayer
## The dialog box: portrait + name + typewriter text, and choice menus.
## Usage from any script:
##   await Dialog.say("NURSE_HELLO", "lubinoso", "happy")
##   var i := await Dialog.choose(["NURSE_HEAL", "NURSE_FLIRT", "NURSE_LEAVE"])
## Text keys go through line(), which prefers a version for the character
## you're playing ("KEY.pollo") and falls back to the plain key.

signal _advanced

const CHARS_PER_SEC := 60.0
const BOX := Rect2(6, 198, 468, 66)
const PORTRAIT_SIZE := 56
## Menus with more options than this use two columns.
const MAX_ROWS := 5
## Speakers with a portrait set: <id>_portrait.png, <id>_portrait_<mood>.png.
const NAME_KEYS := {
	"crispo": "CHAR_CRISPO", "pollo": "CHAR_POLLO", "g8": "CHAR_G8", "liandro": "CHAR_LIANDRO",
	"lubinoso": "NAME_LUBINOSO", "polla": "NAME_POLLA", "kid": "NAME_KID", "bonaldes": "NAME_BONALDES",
	"arepera": "NAME_AREPERA", "neighbor": "NAME_NEIGHBOR", "vecina": "NAME_NEIGHBOR", "portu": "NAME_PORTU",
	"boatman": "NAME_BOATMAN", "fisher": "NAME_FISHER", "river_girl": "NAME_RIVER_GIRL",
	"primitivo": "NAME_PRIMITIVO", "manuel": "NAME_MANUEL", "vendor": "NAME_VENDOR", "phone_guy": "NAME_PHONE_GUY", "oldman": "NAME_OLDMAN",
	"ziuling": "NAME_ZIULING", "ruben": "NAME_RUBEN", "vieja_salia": "NAME_VIEJA_SALIA",
	"rafa": "NAME_RAFA", "coplero": "NAME_COPLERO", "mototaxi": "NAME_MOTOTAXI", "sayona": "NAME_SAYONA", "jhosttyn": "NAME_JHOSTTYN", "diablo": "NAME_DIABLO",
	"cachapera": "NAME_CACHAPERA", "gallero": "NAME_GALLERO", "pajarero": "NAME_PAJARERO", "excursionista": "NAME_EXCURSIONISTA",
	"fresera": "NAME_FRESERA", "gocho": "NAME_GOCHO", "ciclista": "NAME_CICLISTA", "camionero": "NAME_CAMIONERO",
	"ana": "NAME_ANA", "marjan": "NAME_MARJAN", "guache": "NAME_GUACHE", "tio_manuel": "NAME_TIO_MANUEL",
	"valecillo": "NAME_VALECILLO", "oscar": "NAME_OSCAR", "cristancho": "NAME_CRISTANCHO",
	"carmelo": "NAME_CARMELO", "carmen": "NAME_CARMEN", "jesus_malo": "NAME_JESUS_MALO", "yisu": "NAME_YISU",
	"jorge": "NAME_JORGE", "parapentista": "NAME_PARAPENTISTA", "chofer": "NAME_CHOFER",
	"pastelera": "NAME_PASTELERA", "profesor": "NAME_PROFESOR", "hincha": "NAME_HINCHA",
	"pimpinero": "NAME_PIMPINERO", "turista": "NAME_TURISTA",
}

var active := false
var _panel: Panel
var _portrait: TextureRect
var _name: Label
var _text: Label
var _arrow: Label
var _choices: GridContainer
var _typing := false
var _last_press_ms := 0
var _picked := -1
var _cancel_index := -1


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = Panel.new()
	_panel.position = BOX.position
	_panel.size = BOX.size
	_panel.add_theme_stylebox_override("panel", box_style())
	add_child(_panel)
	_portrait = TextureRect.new()
	_portrait.position = Vector2(6, 5)
	_portrait.size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_panel.add_child(_portrait)
	_name = Label.new()
	_name.add_theme_color_override("font_color", Color("ffd166"))
	_panel.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_text)
	_arrow = Label.new()
	_arrow.text = "▼"
	_arrow.position = BOX.size - Vector2(14, 16)
	_panel.add_child(_arrow)
	_choices = GridContainer.new()
	_choices.add_theme_constant_override("h_separation", 2)
	_choices.add_theme_constant_override("v_separation", 1)
	add_child(_choices)
	_choices.hide()
	_panel.hide()


static func box_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("1d2333ee")
	s.border_color = Color("e9ecef")
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	return s


## Text for a key, preferring the version for the character you're playing.
func line(key: String, args := {}) -> String:
	var specific := "%s.%s" % [key, GameState.player_id]
	var text := tr(specific)
	if text == specific:
		text = tr(key)
	return text.format(args) if not args.is_empty() else text


func say(key: String, who := "", mood := "", args := {}) -> void:
	active = true
	_show_speaker(who, mood)
	_panel.show()
	# Text longer than the box is shown in several pages, one press each.
	for page in paginate(_text, line(key, args)):
		_text.text = page
		_text.visible_characters = 0
		_arrow.hide()
		_typing = true
		var total := _text.get_total_character_count()
		var shown := 0.0
		while _typing and shown < total:
			shown += get_process_delta_time() * CHARS_PER_SEC * Settings.text_speed
			_text.visible_characters = int(shown)
			await get_tree().process_frame
		_typing = false
		_text.visible_characters = -1
		_arrow.show()
		await _advanced
	_panel.hide()
	active = false


## Splits text into pages that fit the label's box (by whole words; line
## breaks are kept). Used by dialogs and battle messages.
static func paginate(label: Label, text: String) -> Array:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var line_h := font.get_height(font_size)
	var max_lines := maxi(1, floori((label.size.y + 1) / (line_h + label.get_theme_constant("line_spacing"))))
	var width := label.size.x
	var fits := func(t: String) -> bool:
		var h := font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y
		return roundi(h / line_h) <= max_lines
	if fits.call(text):
		return [text]
	var pages := []
	var current := ""
	for word in text.replace("\n", " \n ").split(" ", false):
		var candidate: String
		if word == "\n":
			candidate = current + "\n"
		elif current == "" or current.ends_with("\n"):
			candidate = current + word
		else:
			candidate = current + " " + word
		if current == "" or fits.call(candidate):
			current = candidate
		else:
			pages.append(current.strip_edges())
			current = "" if word == "\n" else word
	if current.strip_edges() != "":
		pages.append(current.strip_edges())
	return pages


## Several lines in a row from the same speaker.
func say_all(keys: Array, who := "", mood := "") -> void:
	for k in keys:
		await say(k, who, mood)


## Shows a menu of options (translation keys or ready text). Returns the index.
## With a prompt key, the prompt stays on screen above the box.
## cancel_index: the option picked by B/Esc or a tap outside the buttons
## (-1 means you must pick one).
func choose(options: Array, prompt := "", who := "", mood := "", cancel_index := -1) -> int:
	active = true
	_cancel_index = cancel_index
	if prompt != "":
		_show_speaker(who, mood)
		_text.text = line(prompt)
		_text.visible_characters = -1
		_arrow.hide()
		_panel.show()
	for c in _choices.get_children():
		c.queue_free()
	_picked = -1
	# Long menus go in two columns so they fit above the box.
	_choices.columns = 2 if options.size() > MAX_ROWS else 1
	var buttons := []
	for i in options.size():
		var b := Button.new()
		b.text = tr(options[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if _choices.columns > 1:
			b.custom_minimum_size.x = 150
		b.pressed.connect(func(): _picked = i; Audio.play_sfx("select"); _advanced.emit())
		_choices.add_child(b)
		buttons.append(b)
	await get_tree().process_frame
	_choices.reset_size()
	_choices.position = Vector2(BOX.end.x - _choices.size.x, BOX.position.y - _choices.size.y - 2)
	_choices.show()
	buttons[0].grab_focus()
	while _picked < 0:
		await _advanced
	_choices.hide()
	_panel.hide()
	active = false
	_cancel_index = -1
	return _picked


func _show_speaker(who: String, mood: String) -> void:
	var tex := portrait(who, mood)
	_portrait.texture = tex
	_portrait.visible = tex != null
	var left := 6.0 + (PORTRAIT_SIZE + 6.0 if tex else 0.0)
	_name.text = tr(NAME_KEYS[who]) if NAME_KEYS.has(who) else ""
	_name.position = Vector2(left, 3)
	var top := 17.0 if _name.text != "" else 6.0
	_text.position = Vector2(left, top)
	_text.size = Vector2(BOX.size.x - left - 16, BOX.size.y - top - 4)


## Speakers who use someone else's art.
const SAME_ART := {"vieja_salia": "neighbor"}


static func portrait(who: String, mood := "") -> Texture2D:
	if who == "":
		return null
	who = SAME_ART.get(who, who)
	for path in ["res://assets/trainers/%s_portrait_%s.png" % [who, mood], "res://assets/trainers/%s_portrait.png" % who]:
		if mood == "" and path.ends_with("_.png"):
			continue
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _input(event: InputEvent) -> void:
	if not active:
		return
	if _choices.visible:
		_choice_input(event)
		return
	# Taps arrive as mouse clicks (Godot emulates mouse from touch by default).
	var pressed: bool = event.is_action_pressed("accept") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	# Tapping the on-screen A button sends both an "accept" and a click; count it once.
	var now := Time.get_ticks_msec()
	if now - _last_press_ms < 150:
		return
	_last_press_ms = now
	if _typing:
		_typing = false
	else:
		_advanced.emit()


## While a menu is open: B/Esc or a tap outside the buttons cancels it.
func _choice_input(event: InputEvent) -> void:
	if _cancel_index < 0:
		return
	var tapped_outside: bool = event is InputEventMouseButton and event.pressed 			and event.button_index == MOUSE_BUTTON_LEFT 			and not _choices.get_global_rect().has_point(event.position)
	if event.is_action_pressed("cancel") or tapped_outside:
		get_viewport().set_input_as_handled()
		_picked = _cancel_index
		_advanced.emit()
