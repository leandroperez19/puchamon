class_name Puchadex
extends CanvasLayer
## The Puchadex: every species in data/species.json order. Unseen ones show
## "???", seen ones their sprite and types, caught ones also their entry
## (DEX_<ID> in translations.csv).
## Usage: await Puchadex.open(self)

signal closed

var _sprite: TextureRect
var _unknown: Label
var _name: Label
var _types: HBoxContainer
var _state: Label
var _trait: Label
var _entry: Label


static func open(parent: Node) -> void:
	var dex := Puchadex.new()
	parent.get_tree().root.add_child.call_deferred(dex)
	await dex.closed
	dex.queue_free()


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := Panel.new()
	bg.position = Vector2(4, 4)
	bg.size = Vector2(472, 262)
	bg.add_theme_stylebox_override("panel", Dialog.box_style())
	add_child(bg)

	var title := Label.new()
	title.position = Vector2(12, 6)
	title.add_theme_color_override("font_color", Color("ffd166"))
	title.text = tr("DEX_TITLE").format({"seen": GameState.dex_seen.size(), "caught": GameState.dex_caught.size()})
	add_child(title)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(10, 24)
	scroll.size = Vector2(176, 206)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 164
	list.add_theme_constant_override("separation", 1)
	scroll.add_child(list)

	_sprite = TextureRect.new()
	_sprite.position = Vector2(196, 26)
	_sprite.size = Vector2(96, 96)
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_sprite)
	_unknown = Label.new()
	_unknown.text = "?"
	_unknown.position = _sprite.position
	_unknown.size = _sprite.size
	_unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_unknown.add_theme_font_size_override("font_size", 40)
	_unknown.add_theme_color_override("font_color", Color("6c757d"))
	add_child(_unknown)
	_name = Label.new()
	_name.position = Vector2(302, 30)
	_name.add_theme_font_size_override("font_size", 20)
	add_child(_name)
	_types = HBoxContainer.new()
	_types.position = Vector2(302, 58)
	_types.add_theme_constant_override("separation", 4)
	add_child(_types)
	_state = Label.new()
	_state.position = Vector2(302, 82)
	_state.add_theme_color_override("font_color", Color("adb5bd"))
	add_child(_state)
	_trait = Label.new()
	_trait.position = Vector2(302, 102)
	_trait.add_theme_font_size_override("font_size", 12)
	_trait.add_theme_color_override("font_color", Color("ffd166"))
	add_child(_trait)
	_entry = Label.new()
	_entry.position = Vector2(196, 128)
	_entry.size = Vector2(270, 108)
	_entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_entry)

	var back := Button.new()
	back.text = tr("BACK")
	back.position = Vector2(10, 236)
	back.size = Vector2(80, 24)
	back.pressed.connect(func(): Audio.play_sfx("cancel"); closed.emit())
	add_child(back)

	var first: Button = null
	var number := 0
	for id in Data.species_db:
		number += 1
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var seen: bool = GameState.dex_seen.has(id)
		b.text = "%03d  %s%s" % [number, Data.species(id).name if seen else "???",
				"  ●" if GameState.dex_caught.has(id) else ""]
		b.focus_entered.connect(_show.bind(id, number))
		b.pressed.connect(_show.bind(id, number))
		list.add_child(b)
		if first == null:
			first = b
	await get_tree().process_frame
	first.grab_focus()


func _show(id: String, number: int) -> void:
	var seen: bool = GameState.dex_seen.has(id)
	var caught: bool = GameState.dex_caught.has(id)
	var data := Data.species(id)
	_sprite.visible = seen
	_unknown.visible = not seen
	if seen:
		_sprite.texture = Data.creature_texture(id, "front")
	_name.text = "%03d  %s" % [number, data.name if seen else "???"]
	for c in _types.get_children():
		c.queue_free()
	if seen:
		for t in data.get("types", []):
			var tag := Label.new()
			tag.text = " %s " % tr("TYPE_" + t.to_upper())
			tag.add_theme_font_size_override("font_size", 12)
			var style := StyleBoxFlat.new()
			style.bg_color = Data.type_color(t)
			style.set_corner_radius_all(2)
			tag.add_theme_stylebox_override("normal", style)
			tag.add_theme_color_override("font_color", Color("1d2333"))
			_types.add_child(tag)
	_state.text = tr("DEX_CAUGHT" if caught else ("DEX_SEEN" if seen else "DEX_UNKNOWN"))
	_trait.text = "%s: %s" % [tr("TRAIT"), tr("TRAIT_" + data.get("trait", "").to_upper())] if caught else ""
	_entry.text = Dialog.line("DEX_" + id.to_upper()) if caught else (tr("DEX_NO_ENTRY") if seen else "")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel") or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		Audio.play_sfx("cancel")
		closed.emit()
