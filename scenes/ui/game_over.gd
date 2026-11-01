extends Control
## Pollo's special game over (plan 2.3): he flirted with Lubinoso and his
## girlfriend dumped him. Continue reloads the autosave from the heal center.

var _leaving := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	Audio.play_sfx("game_over")
	Audio.play_track("game_over")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var big := _label(tr("GAME_OVER"), 40, Color("ef476f"), 50)
	big.add_theme_color_override("font_outline_color", Color("6a040f"))
	big.add_theme_constant_override("outline_size", 6)
	_label(tr("GAME_OVER_POLLO"), 14, Color.WHITE, 112)
	_label(tr("GAME_OVER_COUNT").format({"n": GameState.pollo_breakups}), 10, Color("adb5bd"), 140)
	var face := TextureRect.new()
	face.texture = Dialog.portrait("pollo", "surprised")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.position = Vector2(20, 150)
	face.size = Vector2(80, 80)
	add_child(face)
	var b := Button.new()
	b.text = tr("CONTINUE")
	b.position = Vector2(190, 200)
	b.size = Vector2(100, 26)
	b.pressed.connect(_continue)
	add_child(b)
	b.grab_focus.call_deferred()


func _label(text: String, size: int, color: Color, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(480, size + 8)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _continue() -> void:
	if _leaving:
		return
	_leaving = true
	# The breakup counter survives the reload; everything else rewinds.
	var breakups := GameState.pollo_breakups
	SaveManager.load_slot(GameState.slot)
	GameState.pollo_breakups = breakups
	SaveManager.autosave()
	SceneRouter.go_to(WorldMap.SCENE)
