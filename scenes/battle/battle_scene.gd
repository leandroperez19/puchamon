class_name BattleScene
extends CanvasLayer
## Battle presentation. All rules live in BattleEngine; this only shows the
## events it returns and asks the player for commands.
## Usage: var outcome := await BattleScene.run(self, engine, "pollo")

## Trainers with their own battle music (assets/audio/music/<track>.ogg).
const SPECIAL_TRACKS := {"lubinoso": "battle_flirt", "diablo": "battle_diablo"}

signal finished(outcome: int)

const FOE_POS := Vector2(322, 32)
const PLAYER_POS := Vector2(72, 100)
const CHARS_PER_SEC := 70.0
const STATUS_COLORS := {"sleep": Color("6c757d"), "burn": Color("e76f51"),
		"paralysis": Color("c9a227"), "poison": Color("8e44ad")}

var engine: BattleEngine
## Trainer id for the trainer picture (e.g. "pollo", "lubinoso"), "" for wild.
var trainer_sprite := ""

var _foe_sprite: TextureRect
var _player_sprite: TextureRect
var _trainer: TextureRect
var _foe_box: Dictionary
var _player_box: Dictionary
var _msg: Label
var _menu: GridContainer
var _party_panel: Panel
var _typing := false
var _last_press_ms := 0
var _choice := -1
var _back_index := -1
var _party_can_cancel := false
var _back_button: Button

signal _advanced
signal _chosen


static func run(parent: Node, battle: BattleEngine, trainer_id := "") -> int:
	var scene := BattleScene.new()
	scene.engine = battle
	scene.trainer_sprite = trainer_id
	parent.add_child(scene)
	var outcome: int = await scene.finished
	scene.queue_free()
	return outcome


func _ready() -> void:
	layer = 40
	add_to_group("battle")
	if engine.is_wild():
		Audio.play_track("battle_wild")
	else:
		Audio.play_track(SPECIAL_TRACKS.get(trainer_sprite, "battle_trainer"))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_loop()


# ---------------------------------------------------------------- layout

func _build() -> void:
	var bg := _Backdrop.new()
	bg.size = Vector2(480, 270)
	add_child(bg)
	_trainer = _sprite_rect(FOE_POS)
	_trainer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_trainer.hide()
	_foe_sprite = _sprite_rect(FOE_POS)
	_player_sprite = _sprite_rect(PLAYER_POS)
	_foe_sprite.modulate.a = 0
	_player_sprite.modulate.a = 0
	_foe_box = _info_box(Vector2(14, 14), false)
	_player_box = _info_box(Vector2(290, 144), true)
	_foe_box.panel.hide()
	_player_box.panel.hide()

	var bottom := Panel.new()
	bottom.position = Vector2(0, 200)
	bottom.size = Vector2(480, 70)
	bottom.add_theme_stylebox_override("panel", Dialog.box_style())
	add_child(bottom)
	_msg = Label.new()
	_msg.position = Vector2(10, 8)
	_msg.size = Vector2(250, 56)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bottom.add_child(_msg)
	_menu = GridContainer.new()
	_menu.columns = 2
	_menu.position = Vector2(196, 206)
	_menu.add_theme_constant_override("h_separation", 2)
	_menu.add_theme_constant_override("v_separation", 2)
	add_child(_menu)

	_party_panel = Panel.new()
	_party_panel.position = Vector2(90, 12)
	_party_panel.size = Vector2(300, 184)
	_party_panel.add_theme_stylebox_override("panel", Dialog.box_style())
	_party_panel.hide()
	add_child(_party_panel)


func _sprite_rect(pos: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.position = pos
	r.size = Vector2(96, 96)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(r)
	return r


func _info_box(pos: Vector2, is_player: bool) -> Dictionary:
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(176, 46 if is_player else 34)
	p.add_theme_stylebox_override("panel", Dialog.box_style())
	add_child(p)
	var name_label := Label.new()
	name_label.position = Vector2(6, 2)
	p.add_child(name_label)
	var lv := Label.new()
	lv.position = Vector2(130, 2)
	p.add_child(lv)
	# Status badge (DOR, QUE, ELE, ENV) left of the level.
	var status := Label.new()
	status.position = Vector2(100, 4)
	status.size = Vector2(26, 11)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 8)
	var badge := StyleBoxFlat.new()
	badge.set_corner_radius_all(2)
	status.add_theme_stylebox_override("normal", badge)
	status.hide()
	p.add_child(status)
	var hp_label := Label.new()
	hp_label.text = tr("HP")
	hp_label.position = Vector2(6, 17)
	hp_label.add_theme_font_size_override("font_size", 8)
	hp_label.add_theme_color_override("font_color", Color("ffd166"))
	p.add_child(hp_label)
	var hp := _bar(p, Rect2(24, 21, 144, 4), Color("57cc99"))
	var box := {"panel": p, "name": name_label, "lv": lv, "hp": hp, "status": status}
	if is_player:
		var nums := Label.new()
		nums.position = Vector2(100, 26)
		nums.size = Vector2(68, 12)
		nums.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.add_child(nums)
		box.nums = nums
		box.xp = _bar(p, Rect2(6, 41, 162, 2), Color("4cc9f0"))
	return box


## A flat bar: dark background with a fill whose width is tweened.
func _bar(parent: Control, r: Rect2, color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.position = r.position
	bg.size = r.size
	bg.color = Color("3a3f4b")
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.size = r.size
	fill.color = color
	bg.add_child(fill)
	return fill


func _set_bar(fill: ColorRect, ratio: float) -> void:
	var width: float = (fill.get_parent() as Control).size.x * clampf(ratio, 0.0, 1.0)
	create_tween().tween_property(fill, "size:x", width, 0.35)


class _Backdrop extends Control:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 480, 150), Color("a8dadc"))
		draw_rect(Rect2(0, 150, 480, 120), Color("90be6d"))
		_ellipse(Vector2(370, 124), Vector2(70, 12))
		_ellipse(Vector2(120, 190), Vector2(80, 14))

	func _ellipse(c: Vector2, r: Vector2) -> void:
		var pts := PackedVector2Array()
		for i in 32:
			var a := TAU * i / 32.0
			pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		draw_colored_polygon(pts, Color("6a994e"))


# ---------------------------------------------------------------- flow

func _loop() -> void:
	await _play(engine.start())
	while engine.outcome == BattleEngine.Outcome.ONGOING:
		if engine.needs_switch:
			var i: int = await _pick_party(true)
			await _play(engine.switch_to(i))
			continue
		var cmd: int = await _menu_choice([tr("FIGHT"), tr("BAG"), tr("PARTY"), tr("RUN")],
				tr("WHAT_WILL").format({"name": engine.player().display_name()}))
		var events := []
		match cmd:
			0:
				var moves: Array = engine.player().moves
				var labels := moves.map(func(m): return tr("MOVE_" + m.to_upper()))
				labels.append(tr("BACK"))
				var colors := moves.map(func(m): return Data.type_color(Data.move(m).type))
				var mi: int = await _menu_choice(labels, tr("WHAT_WILL").format({"name": engine.player().display_name()}),
						colors, labels.size() - 1)
				if mi < moves.size():
					events = engine.use_move(mi)
			1:
				var bi: int = await _menu_choice([tr("ITEM_POTION").format({"n": GameState.item_count("potion")}),
						tr("ITEM_BALL").format({"n": GameState.item_count("ball")}),
						tr("ITEM_REMEDY").format({"n": GameState.item_count("remedy")}), tr("BACK")], "", [], 3)
				if bi == 0:
					events = engine.use_potion()
				elif bi == 1:
					events = engine.throw_ball()
				elif bi == 2:
					events = engine.use_remedy()
			2:
				var pi: int = await _pick_party(false)
				if pi >= 0:
					events = engine.switch_to(pi)
			3:
				events = engine.run()
		if not events.is_empty():
			await _play(events)
	if engine.outcome == BattleEngine.Outcome.WON:
		Audio.stop_music(0.2)
		Audio.play_sfx("victory")
	await get_tree().create_timer(0.3).timeout
	finished.emit(engine.outcome)


func _play(events: Array) -> void:
	for e in events:
		if e.has("foe"):
			_update_box(_foe_box, e.foe)
			_set_species(_foe_sprite, e.foe.species, "front", e.foe.get("rare", false))
		if e.has("player"):
			_update_box(_player_box, e.player)
			_set_species(_player_sprite, e.player.species, "back", e.player.get("rare", false))
		if e.get("show_trainer", false):
			_show_trainer()
		if e.get("hide_foe", false):
			_fade(_foe_sprite, 0.0)
			_foe_box.panel.hide()
		if e.get("hide_player", false):
			_fade(_player_sprite, 0.0)
			_player_box.panel.hide()
		if e.has("sfx"):
			Audio.play_sfx(e.sfx)
		await _animate(e.get("anim", ""))
		if e.get("text", "") != "":
			await _message(e.text)


func _show_trainer() -> void:
	var tex := _trainer_texture(trainer_sprite)
	if tex == null:
		return
	_trainer.texture = tex
	_trainer.modulate.a = 1.0
	_trainer.show()
	_foe_sprite.modulate.a = 0.0


static func _trainer_texture(id: String) -> Texture2D:
	var path := "res://assets/trainers/%s.png" % id
	if ResourceLoader.exists(path):
		return load(path)
	return Dialog.portrait(id)


func _set_species(rect: TextureRect, species_id: String, side: String, rare := false) -> void:
	var key := species_id + ("*" if rare else "")
	if rect.get_meta("species", "") != key:
		rect.texture = Data.rare_texture(species_id, side) if rare else Data.creature_texture(species_id, side)
		rect.set_meta("species", key)


func _update_box(box: Dictionary, snap: Dictionary) -> void:
	box.panel.show()
	box.name.text = snap.name + (" ✦" if snap.get("rare", false) else "")
	box.lv.text = "%s %d" % [tr("LV"), snap.level]
	var status: String = snap.get("status", "")
	box.status.visible = status != ""
	if status != "":
		box.status.text = tr("STATUS_TAG_" + status.to_upper())
		(box.status.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = STATUS_COLORS[status]
	var bar: ColorRect = box.hp
	var ratio := float(snap.hp) / maxf(snap.max_hp, 1)
	bar.color = Color("57cc99") if ratio > 0.5 else (Color("ffd166") if ratio > 0.2 else Color("ef476f"))
	_set_bar(bar, ratio)
	if box.has("nums"):
		box.nums.text = "%d/%d" % [snap.hp, snap.max_hp]
		_set_bar(box.xp, snap.xp)


func _fade(rect: CanvasItem, alpha: float, t := 0.2) -> void:
	create_tween().tween_property(rect, "modulate:a", alpha, t)


func _animate(anim: String) -> void:
	match anim:
		"rare_sparkle":
			await _sparkle(_foe_sprite)
		"foe_enter":
			_trainer.hide()
			_foe_sprite.position = FOE_POS + Vector2(60, 0)
			_foe_sprite.modulate = Color(1, 1, 1, 0)
			var t := create_tween().set_parallel()
			t.tween_property(_foe_sprite, "position", FOE_POS, 0.3)
			t.tween_property(_foe_sprite, "modulate:a", 1.0, 0.3)
			await t.finished
		"player_enter":
			_player_sprite.position = PLAYER_POS - Vector2(60, 0)
			_player_sprite.modulate = Color(1, 1, 1, 0)
			var t := create_tween().set_parallel()
			t.tween_property(_player_sprite, "position", PLAYER_POS, 0.3)
			t.tween_property(_player_sprite, "modulate:a", 1.0, 0.3)
			await t.finished
		"player_attack":
			await _lunge(_player_sprite, PLAYER_POS, Vector2(14, -6))
		"foe_attack":
			await _lunge(_foe_sprite, FOE_POS, Vector2(-14, 6))
		"player_hit":
			Audio.play_sfx("hit")
			await _blink(_player_sprite)
		"foe_hit":
			Audio.play_sfx("hit")
			await _blink(_foe_sprite)
		"player_faint":
			Audio.play_sfx("faint")
			await _faint(_player_sprite, PLAYER_POS)
		"foe_faint":
			Audio.play_sfx("faint")
			await _faint(_foe_sprite, FOE_POS)
		"ball":
			Audio.play_sfx("ball")
			var t := create_tween()
			t.tween_property(_foe_sprite, "modulate", Color(1, 0.3, 0.3, 1), 0.15)
			t.tween_property(_foe_sprite, "modulate", Color.WHITE, 0.15)
			await t.finished
		"evolve":
			var t := create_tween()
			for i in 3:
				t.tween_property(_player_sprite, "modulate", Color(4, 4, 4, 1), 0.15)
				t.tween_property(_player_sprite, "modulate", Color.WHITE, 0.15)
			await t.finished


## Rare color: a few stars pop around the sprite while it flashes.
func _sparkle(rect: Control) -> void:
	var center := rect.position + rect.size / 2
	for i in 6:
		var star := Label.new()
		star.text = "✦"
		star.add_theme_color_override("font_color", Color("ffd166"))
		var angle := TAU * i / 6.0
		star.position = center + Vector2(cos(angle), sin(angle)) * 30 - Vector2(5, 8)
		add_child(star)
		var t := create_tween().set_parallel()
		t.tween_property(star, "position", star.position + Vector2(cos(angle), sin(angle)) * 18, 0.6)
		t.tween_property(star, "modulate:a", 0.0, 0.6)
		t.chain().tween_callback(star.queue_free)
	for i in 3:
		await create_tween().tween_property(rect, "modulate", Color(2, 2, 2), 0.1).finished
		await create_tween().tween_property(rect, "modulate", Color.WHITE, 0.1).finished


func _lunge(rect: Control, home: Vector2, delta: Vector2) -> void:
	var t := create_tween()
	t.tween_property(rect, "position", home + delta, 0.08)
	t.tween_property(rect, "position", home, 0.12)
	await t.finished


func _blink(rect: Control) -> void:
	var t := create_tween()
	for i in 3:
		t.tween_property(rect, "modulate:a", 0.2, 0.05)
		t.tween_property(rect, "modulate:a", 1.0, 0.05)
	await t.finished


func _faint(rect: Control, home: Vector2) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(rect, "position", home + Vector2(0, 30), 0.3)
	t.tween_property(rect, "modulate:a", 0.0, 0.3)
	await t.finished
	rect.position = home


# ---------------------------------------------------------------- input

func _message(text: String) -> void:
	_clear_menu()
	for page in Dialog.paginate(_msg, text):
		_msg.text = page
		_msg.visible_characters = 0
		_typing = true
		var total := _msg.get_total_character_count()
		var shown := 0.0
		while _typing and shown < total:
			shown += get_process_delta_time() * CHARS_PER_SEC * Settings.text_speed
			_msg.visible_characters = int(shown)
			await get_tree().process_frame
		_typing = false
		_msg.visible_characters = -1
		await _advanced


func _input(event: InputEvent) -> void:
	if _menu.get_child_count() > 0 or _party_panel.visible:
		_menu_input(event)
		return
	var pressed: bool = event.is_action_pressed("accept") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	var now := Time.get_ticks_msec()
	if now - _last_press_ms < 150:
		return
	_last_press_ms = now
	if _typing:
		_typing = false
	else:
		_advanced.emit()


## B/Esc, or a tap outside the buttons, means "Atrás" in menus that have one.
func _menu_input(event: InputEvent) -> void:
	var tapped_outside: bool = event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and not _menu.get_global_rect().has_point(event.position) \
			and not (is_instance_valid(_back_button) and _back_button.get_global_rect().has_point(event.position)) \
			and not (_party_panel.visible and _party_panel.get_global_rect().has_point(event.position))
	if not (event.is_action_pressed("cancel") or tapped_outside):
		return
	if _party_panel.visible and _party_can_cancel:
		get_viewport().set_input_as_handled()
		_choice = -1
		_chosen.emit()
	elif not _party_panel.visible and _back_index >= 0:
		get_viewport().set_input_as_handled()
		_choice = _back_index
		_chosen.emit()


func _clear_menu() -> void:
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	if is_instance_valid(_back_button):
		_back_button.queue_free()
	_back_button = null


## back_index: the option B/Esc or a tap outside picks (-1: none, must choose).
func _menu_choice(labels: Array, prompt: String, colors := [], back_index := -1) -> int:
	_msg.text = prompt
	_msg.visible_characters = -1
	_clear_menu()
	_choice = -1
	_back_index = back_index
	for i in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.clip_text = true
		b.pressed.connect(func(): _choice = i; Audio.play_sfx("select"); _chosen.emit())
		# "Atrás" sits on its own at the bottom-left of the text box, so the
		# 2x2 grid of moves always fits on screen.
		if i == back_index:
			b.position = Vector2(8, 242)
			b.size = Vector2(80, 22)
			add_child(b)
			_back_button = b
			continue
		b.custom_minimum_size = Vector2(138, 28)
		# Slim side padding so "Venirse Arriba" or "Puchabola ×5" fit in half
		# the width. Moves are tinted with their type's color.
		var base: Color = colors[i].darkened(0.35) if i < colors.size() else Color("3a3f4b")
		for state in ["normal", "hover", "pressed", "disabled"]:
			var s := StyleBoxFlat.new()
			s.bg_color = base.lightened(0.15) if state == "hover" else (base.darkened(0.2) if state == "pressed" else base)
			s.set_corner_radius_all(3)
			s.content_margin_left = 3
			s.content_margin_right = 3
			b.add_theme_stylebox_override(state, s)
		_menu.add_child(b)
	await get_tree().process_frame
	(_menu.get_child(0) as Button).grab_focus()
	await _chosen
	var picked := _choice
	_back_index = -1
	_clear_menu()
	# Let the press that picked this finish before the next screen listens.
	await get_tree().process_frame
	return picked


## Party list. Returns the index, or -1 if cancelled (not allowed when forced).
func _pick_party(forced: bool) -> int:
	for c in _party_panel.get_children():
		c.queue_free()
	var list := VBoxContainer.new()
	list.position = Vector2(8, 8)
	list.size = Vector2(284, 168)
	_party_panel.add_child(list)
	var title := Label.new()
	title.text = tr("CHOOSE_MON")
	list.add_child(title)
	_choice = -1
	var first: Button = null
	for i in GameState.party.size():
		var m: Monster = GameState.party[i]
		var b := Button.new()
		b.text = "%s   %s %d   %s %d/%d" % [m.display_name(), tr("LV"), m.level, tr("HP"), m.hp, m.max_hp()]
		if m.status != "":
			b.text += "   " + tr("STATUS_TAG_" + m.status.to_upper())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = m.fainted()
		b.pressed.connect(func(): _choice = i; _chosen.emit())
		list.add_child(b)
		if first == null and not b.disabled:
			first = b
	_party_can_cancel = not forced
	if not forced:
		var back := Button.new()
		back.text = tr("BACK")
		back.pressed.connect(func(): _choice = -1; _chosen.emit())
		list.add_child(back)
	_party_panel.show()
	await get_tree().process_frame
	if first:
		first.grab_focus()
	await _chosen
	_party_panel.hide()
	await get_tree().process_frame
	return _choice
