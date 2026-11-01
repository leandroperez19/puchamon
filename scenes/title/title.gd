extends Control
## Title screen → save slot → character select → the game.

const CHARACTERS := ["crispo", "pollo", "g8", "liandro"]
const START_AT := Vector2i(14, 14)

var _box: VBoxContainer
var _desc: Label
var _leaving := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("1d2333"))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("1d2333")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := Label.new()
	title.text = "PUCHAMON"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("ffd166"))
	title.add_theme_color_override("font_outline_color", Color("ef476f"))
	title.add_theme_constant_override("outline_size", 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 18)
	title.size = Vector2(480, 44)
	add_child(title)
	var sub := Label.new()
	sub.text = tr("TITLE_SUBTITLE")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 62)
	sub.size = Vector2(480, 14)
	add_child(sub)
	# The four friends standing under the title.
	for i in CHARACTERS.size():
		var s := Sprite2D.new()
		s.texture = Data.walk_sheet(CHARACTERS[i])
		s.hframes = 3
		s.vframes = 4
		s.frame = 1
		s.scale = Vector2(1.25, 1.25)
		s.position = Vector2(180 + i * 40, 98)
		add_child(s)
	_desc = Label.new()
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Above the buttons, so up to 5 buttons fit below it.
	_desc.position = Vector2(0, 120)
	_desc.size = Vector2(480, 14)
	_desc.add_theme_color_override("font_color", Color("adb5bd"))
	add_child(_desc)
	_box = VBoxContainer.new()
	# Fixed width, centered: every button gets the same width, so a long
	# "Espacio 1: Liandro · Nv 8 · 0h09" doesn't push the list off-center.
	_box.position = Vector2(110, 142)
	_box.size = Vector2(260, 118)
	_box.add_theme_constant_override("separation", 2)
	add_child(_box)
	Audio.play_music("res://assets/audio/music/title.ogg")
	_main_menu()


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_desc.text = ""


func _button(text: String, action: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 20)
	b.clip_text = true
	b.disabled = not enabled
	b.pressed.connect(action)
	_box.add_child(b)
	return b


func _focus_first() -> void:
	for c in _box.get_children():
		if c is Button and not c.disabled:
			c.grab_focus.call_deferred()
			return


func _main_menu() -> void:
	_clear()
	var has_save := range(1, SaveManager.SLOT_COUNT + 1).any(func(s): return SaveManager.exists(s))
	_button(tr("TITLE_CONTINUE"), _slots.bind(false), has_save)
	_button(tr("TITLE_NEW"), _slots.bind(true))
	_button(tr("MENU_LANGUAGE"), func():
		Settings.set_locale("en" if Settings.locale == "es" else "es")
		get_tree().reload_current_scene())
	_focus_first()


func _slots(new_game: bool) -> void:
	_clear()
	_desc.text = tr("PICK_SLOT")
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var info := SaveManager.peek(slot)
		var text := tr("SLOT_EMPTY").format({"n": slot})
		if not info.is_empty():
			var lead: Dictionary = info.party[0] if info.get("party", []).size() else {"level": 1}
			var mins := int(info.get("play_time", 0)) / 60
			text = tr("SLOT_INFO").format({"n": slot, "name": tr(Data.CHARACTERS[info.player_id].name_key),
					"level": int(lead.level), "time": "%dh%02d" % [mins / 60, mins % 60]})
		var enabled := new_game or not info.is_empty()
		_button(text, _on_slot.bind(slot, new_game, not info.is_empty()), enabled)
	_button(tr("BACK"), _main_menu)
	_focus_first()


func _on_slot(slot: int, new_game: bool, taken: bool) -> void:
	if not new_game:
		if not _leaving and SaveManager.load_slot(slot):
			_leaving = true
			SceneRouter.go_to(WorldMap.SCENE)
		return
	if taken:
		_clear()
		_desc.text = tr("OVERWRITE")
		_button(tr("YES"), _characters.bind(slot))
		_button(tr("NO"), _slots.bind(true))
		_focus_first()
		return
	_characters(slot)


func _characters(slot: int) -> void:
	_clear()
	_desc.text = tr("PICK_CHAR")
	for id in CHARACTERS:
		var b := _button(tr(Data.CHARACTERS[id].name_key), _start.bind(id, slot))
		b.focus_entered.connect(func(): _desc.text = tr("CHAR_DESC_" + id.to_upper()))
		b.mouse_entered.connect(func(): _desc.text = tr("CHAR_DESC_" + id.to_upper()))
	_button(tr("BACK"), _slots.bind(true))
	_focus_first()


func _start(id: String, slot: int) -> void:
	if _leaving:
		return
	_leaving = true
	GameState.new_game(id, slot)
	WorldMap.go(GameState.START_MAP, START_AT, "up")
