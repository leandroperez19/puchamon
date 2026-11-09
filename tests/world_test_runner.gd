extends Node
## See tests/world_test.gd.

const SLOT := "test"

var _failures := 0
## Which option to pick the next time a dialog menu appears (0 = first).
var next_choice := 0
## Several picks in a row (used first, front to back), for menus that loop.
var choice_queue: Array = []
## Mash A all the time, even during fades (like an impatient player).
var mash := false
var _press_clock := 0.0


func _ready() -> void:
	Engine.time_scale = 4.0
	Settings.text_speed = 20.0
	await _run()
	SaveManager.delete(SLOT)
	print("RESULT: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
	get_tree().quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1


# ---------------------------------------------------------------- auto input

## Keeps any dialog, menu or battle moving: picks next_choice in dialog menus,
## the focused button elsewhere, and advances text.
func _process(delta: float) -> void:
	_press_clock += delta
	if _press_clock < 0.1:
		return
	_press_clock = 0.0
	if Dialog._choices.visible:
		var buttons := Dialog._choices.get_children()
		var pick: int = choice_queue.pop_front() if not choice_queue.is_empty() else next_choice
		if pick < buttons.size():
			(buttons[pick] as Button).pressed.emit()
			next_choice = 0
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is Button and focus.is_visible_in_tree():
		(focus as Button).pressed.emit()
		return
	if mash or Dialog.active or not get_tree().get_nodes_in_group("battle").is_empty():
		_tap("accept")


func _tap(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event.call_deferred(r)


func _map() -> WorldMap:
	return get_tree().current_scene as WorldMap


## Goes to a map and waits until it's loaded and its on_enter event is done.
func _go(map_id: String, at: Vector2i, facing: String) -> WorldMap:
	var old := get_tree().current_scene
	WorldMap.go(map_id, at, facing)
	return await _wait_for_map(map_id, old)


## Waits for a freshly loaded map (not `old`, the scene we're leaving).
func _wait_for_map(map_id: String, old: Node = null) -> WorldMap:
	var limit := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < limit:
		await get_tree().process_frame
		var m := _map()
		if m and m != old and m.id == map_id and is_instance_valid(m.player) and not m.player.frozen 				and not Dialog.active and not SceneRouter._busy:
			return m
	var m := _map()
	_check(false, "map %s loaded (scene %s, frozen %s, dialog %s)" % [map_id,
			get_tree().current_scene.name if get_tree().current_scene else "none",
			m.player.frozen if m and is_instance_valid(m.player) else "-", Dialog.active])
	return m


func _tinted(m: WorldMap) -> bool:
	return m.get_children().any(func(c): return c is CanvasModulate)


## Where a map's "thing" with this event is.
func _thing_cell(map_id: String, event: String) -> Vector2i:
	for t in Data._load_json("res://data/maps/%s.json" % map_id).get("things", []):
		if t.event == event:
			return Vector2i(t.at[0], t.at[1])
	return Vector2i(-1, -1)


func _busy() -> bool:
	var m := _map()
	return not (m and is_instance_valid(m.player) and not m.player.frozen and not Dialog.active
			and get_tree().get_nodes_in_group("battle").is_empty())


## Waits for whatever the last press started (talk, battle...) to finish.
func _wait_idle(seconds := 30.0) -> void:
	var start_limit := Time.get_ticks_msec() + 1500
	while not _busy() and Time.get_ticks_msec() < start_limit:
		await get_tree().process_frame
	var limit := Time.get_ticks_msec() + int(seconds * 1000 / Engine.time_scale) + 4000
	while _busy() and Time.get_ticks_msec() < limit:
		await get_tree().process_frame
	# Let any scene change it triggered (blackout) settle.
	await get_tree().create_timer(0.2).timeout


func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)
	await get_tree().create_timer(0.3).timeout


# ---------------------------------------------------------------- the run

func _run() -> void:
	# New game as Pollo: intro plays, his pet is Cleo, town 1 leader is Ziu-Ling.
	GameState.new_game("pollo", SLOT)
	var m := await _go("los_proceres", Vector2i(14, 14), "up")
	_check(GameState.flag("intro_done"), "intro played")
	_check(GameState.party[0].species_id == "cleo", "Pollo starts with Cleo")
	_check(m.tile(Vector2i(14, 10)) == "B", "town map loaded (bust in the plaza)")

	# Walk north: stops in front of the bust.
	await _hold("move_up", 1.6)
	_check(m.player.cell == Vector2i(14, 11), "walked up to the bust (at %s)" % m.player.cell)
	_check(GameState.position == Vector2i(14, 11), "game state tracked the position")

	# The Vieja salía has a line for each of the friends.
	m = await _go("los_proceres", Vector2i(9, 10), "up")
	_tap("accept")
	for i in 30:
		await get_tree().process_frame
	_check("motopiruetas" in Dialog._text.text and Dialog._name.text == tr("NAME_VIEJA_SALIA"),
			"the Vieja salía tells Pollo off (%s: %s)" % [Dialog._name.text, Dialog._text.text.left(30)])
	await _wait_idle()

	# Gym sign names Ziu-Ling.
	m = await _go("los_proceres", Vector2i(6, 7), "up")
	_tap("accept")
	await _wait_idle()
	var leader_npc: Actor = (await _go("gym_proceres", Vector2i(5, 8), "up")).npcs.get(Vector2i(5, 2))
	_check(leader_npc != null and leader_npc.get_meta("look") == "ziuling", "town 1 leader is Ziu-Ling")
	_check(Data.leaders_for("pollo")[1] == "ruben" and Data.leaders_for("crispo")[1] == "pollo",
			"Bello Monte's leader is Pollo (his cousin Rubén when you play Pollo)")
	_check(Data.leaders_for("crispo")[2] == "manuel" and Data.leaders_for("g8")[2] == "crispo",
			"El Progreso's leader is Crispo (his cousin Manuel when you play Crispo)")

	# Heal center: autosave + respawn, nurse heals.
	m = await _go("heal_center", Vector2i(5, 3), "up")
	_check(GameState.respawn.map == "heal_center", "heal center sets the respawn point")
	GameState.party[0].hp = 1
	next_choice = 0
	_tap("accept")
	await _wait_idle()
	_check(GameState.party[0].hp == GameState.party[0].max_hp(), "Lubinoso heals the party")

	# Pollo flirts: girlfriend, breakup, game over, continue.
	next_choice = 1
	_tap("accept")
	var limit := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < limit:
		await get_tree().process_frame
		if get_tree().current_scene and get_tree().current_scene.name == "GameOver":
			break
	_check(get_tree().current_scene.name == "GameOver", "Pollo flirting ends in game over")
	_check(GameState.pollo_breakups == 1, "breakup counted")
	m = await _wait_for_map("heal_center", get_tree().current_scene)
	_check(m.id == "heal_center" and GameState.pollo_breakups == 1, "continue goes back to the heal center, count kept")

	# Liandro flirts: battle against Lubinoso and Conocán.
	GameState.new_game("liandro", SLOT)
	GameState.party[0] = Monster.create("gigi", 20)
	# The auto-presser always picks the first move, so make it an attack.
	GameState.party[0].moves = ["swipe", "zoomies", "glare", "pump_up"]
	m = await _go("heal_center", Vector2i(5, 3), "up")
	next_choice = 1
	_tap("accept")
	await _wait_idle(60)
	_check(GameState.flag("beat_lubinoso"), "Liandro beats Lubinoso in a flirt battle")

	# Gym as Crispo: beat Ziu-Ling, win the chapa.
	GameState.new_game("crispo", SLOT)
	GameState.party[0] = Monster.create("crisportuga", 20)
	# No random blackout curse on Route 1 for this run (tested in battle_test).
	GameState.set_flag("apagon_route1")
	m = await _go("gym_proceres", Vector2i(5, 3), "up")
	_tap("accept")
	await _wait_idle(90)
	_check(GameState.flag("badge_proceres"), "Crispo beats Ziu-Ling and gets the chapa")
	_check(GameState.money > 300, "leader paid money (%d)" % GameState.money)

	# Arepa stand on Route 1: pick a blessing.
	m = await _go("route1", Vector2i(16, 7), "up")
	_tap("accept")
	await _wait_idle(60)
	_check(GameState.flag("stand_route1"), "arepa stand used")
	# Instant ones aren't carried: Pumagás levels up, the mango wakes a hidden trait.
	_check(GameState.relics.size() == 1 or GameState.party[0].level == 21 or GameState.party[0].hidden,
			"got a blessing (%s)" % [GameState.relics])

	# Mango verde con adobo: pick who eats it, its hidden trait wakes up.
	GameState.party[0].hidden = false
	var mango_lines: Array = await Events._unlock_hidden()
	_check(GameState.party[0].hidden and mango_lines.size() == 1, "mango wakes up the hidden trait (%s)" % [mango_lines])

	# Tall grass: walk back and forth until a wild Puchamon shows up.
	m = await _go("route1", Vector2i(3, 2), "right")
	# Start from an empty Puchadex so meeting an already-seen species still counts.
	var seen := GameState.dex_seen.duplicate()
	GameState.dex_seen.clear()
	var seen_before := 0
	# Encounters are random, so give it plenty of steps.
	for i in 30:
		await _hold("move_right" if i % 2 == 0 else "move_left", 0.7)
		await _wait_idle(60)
		if GameState.dex_seen.size() > seen_before:
			break
	_check(GameState.dex_seen.size() > seen_before, "wild encounter in tall grass")
	GameState.dex_seen.merge(seen)

	# Blackout: lose with a weak team, wake up in the heal center.
	GameState.party[0] = Monster.create("gigi", 2)
	GameState.party.resize(1)
	GameState.respawn = {"map": "heal_center", "position": [5, 4]}
	m = await _go("route1", Vector2i(3, 2), "right")
	m.wild_battle("leondrax", 30)
	m = await _wait_for_map("heal_center", m)
	_check(m.id == "heal_center" and GameState.party[0].hp == GameState.party[0].max_hp(), "blackout wakes you healed at the center")

	# Regression: losing to the leader twice while mashing A used to start a new
	# talk during the fade and crash when the map was gone.
	GameState.new_game("liandro", SLOT)
	GameState.party[0] = Monster.create("gigi", 2)
	for attempt in 2:
		m = await _go("gym_proceres", Vector2i(5, 3), "up")
		mash = true
		_tap("accept")
		m = await _wait_for_map("heal_center", m)
		mash = false
		await _wait_idle()
		_check(m.id == "heal_center" and not GameState.flag("_woke_up_after_blackout"),
				"lost to the leader (try %d): woke up at the center" % (attempt + 1))
		_check(not GameState.flag("badge_proceres"), "no chapa after losing (try %d)" % (attempt + 1))

	# The actual crash guard: while the screen fades to another map, the old
	# map's player can't start anything.
	m = await _go("gym_proceres", Vector2i(5, 3), "up")
	WorldMap.go("heal_center", Vector2i(5, 4), "up")
	await get_tree().process_frame
	_check(SceneRouter.is_busy() and not m.player.can_act(), "player can't act during a fade")
	m = await _wait_for_map("heal_center", m)

	# Menu: saving closes it; B closes it too.
	SaveManager.delete(SLOT)
	m = await _go("los_proceres", Vector2i(14, 14), "up")
	next_choice = 3  # Guardar
	_tap("menu")
	await _wait_idle()
	_check(SaveManager.exists(SLOT) and not Dialog.active, "menu: save writes the slot and closes the menu")
	next_choice = 99  # don't auto-pick anything
	_tap("menu")
	await get_tree().create_timer(0.3).timeout
	_check(Dialog._choices.visible, "menu: opens")
	_tap("cancel")
	await get_tree().create_timer(0.3).timeout
	_check(not Dialog.active, "menu: B closes it")
	next_choice = 0

	# Puchadex: open it from the menu, B closes it, then close the menu.
	var close_index := 8 if OS.is_debug_build() else 6
	choice_queue = [1, close_index]
	_tap("menu")
	await get_tree().create_timer(0.5).timeout
	var dex := get_tree().root.get_children().filter(func(n): return n is Puchadex)
	_check(dex.size() == 1, "menu: Puchadex opens")
	_tap("cancel")
	await _wait_idle()
	_check(get_tree().root.get_children().all(func(n): return not n is Puchadex) and not Dialog.active,
			"Puchadex: B closes it, back to the map")

	# Bodega: walk in from town, buy two Puchabolas, ask for credit (no luck), leave.
	GameState.new_game("pollo", SLOT)
	m = await _go("los_proceres", Vector2i(21, 13), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("bodega_proceres")
	_check(m.id == "bodega_proceres", "walked into the bodega")
	m = await _go("bodega_proceres", Vector2i(5, 3), "up")
	var money := GameState.money
	var balls := GameState.item_count("ball")
	choice_queue = [1, 1, 3, 4]
	_tap("accept")
	await _wait_idle()
	_check(GameState.money == money - 2 * Events.SHOP_ITEMS.ball and GameState.item_count("ball") == balls + 2,
			"bodega: bought 2 Puchabolas (Bs. %d -> %d)" % [money, GameState.money])
	_check(choice_queue.is_empty() and not Dialog.active, "bodega: credit refused, then left")

	# PC in the Centro Puchamon: store a Puchamon, then take it back out.
	GameState.new_game("crispo", SLOT)
	GameState.party.append(Monster.create("pelusin", 3))
	GameState.party[1].hp = 1
	m = await _go("heal_center", Vector2i(9, 2), "up")
	choice_queue = [0, 1, 2]
	_tap("accept")
	await _wait_idle()
	_check(GameState.party.size() == 1 and GameState.box.size() == 1 and GameState.box[0].hp == GameState.box[0].max_hp(),
			"PC: stored Pelusín (and it got healed)")
	choice_queue = [1, 0, 2]
	_tap("accept")
	await _wait_idle()
	_check(GameState.party.size() == 2 and GameState.box.is_empty(), "PC: took Pelusín back out")

	# Team menu: put Pelusín first.
	choice_queue = [0, 1, 0, 2, close_index]
	_tap("menu")
	await _wait_idle()
	_check(GameState.party[0].species_id == "pelusin" and not Dialog.active, "team menu: Pelusín is now first")
	choice_queue.clear()

	# M3: Route 1's road north is closed until the first chapa.
	GameState.new_game("g8", SLOT)
	GameState.set_flag("apagon_route1")
	m = await _go("route1", Vector2i(10, 1), "up")
	_check(m.tile(Vector2i(10, 0)) == "R", "Route 1: the road north is blocked without the chapa")
	GameState.set_flag("badge_proceres")
	m = await _go("route1", Vector2i(10, 1), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("route2")
	_check(m.id == "route2", "with the chapa, Route 1 leads to Route 2")

	# The chalana takes you across the river (paying the fare).
	m = await _go("route2", Vector2i(14, 15), "up")
	var cash := GameState.money
	choice_queue = [0]
	_tap("accept")
	m = await _wait_for_map("route2", m)
	_check(m.player.cell == Vector2i(12, 9) and GameState.money == cash - Events.CHALANA_FARE,
			"chalana: crossed the river for Bs. %d (at %s)" % [Events.CHALANA_FARE, m.player.cell])
	choice_queue.clear()

	# Friends of Bonaldes ride on credit: back across for free.
	GameState.set_flag("beat_bonaldes")
	m = await _go("route2", Vector2i(11, 8), "down")
	cash = GameState.money
	choice_queue = [0]
	_tap("accept")
	m = await _wait_for_map("route2", m)
	_check(m.player.cell == Vector2i(13, 14) and GameState.money == cash,
			"chalana: free ride after beating Bonaldes (at %s, paid %d)" % [m.player.cell, cash - GameState.money])
	choice_queue.clear()

	# Bello Monte: its Centro becomes the respawn point, its leader is tier 2.
	m = await _go("bello_monte", Vector2i(14, 23), "up")
	_check(GameState.flag("visited_bellomonte"), "Bello Monte: first-visit intro played")
	m = await _go("heal_center_bellomonte", Vector2i(5, 4), "up")
	_check(GameState.respawn.map == "heal_center_bellomonte", "Bello Monte's Centro is the new respawn point")
	GameState.party[0] = Monster.create("perro_gei", 30)
	m = await _go("gym_bellomonte", Vector2i(5, 3), "up")
	var leader: Node = m.npcs.values()[0] if m.npcs.size() > 0 else null
	var leader_look: String = leader.get_meta("look") if leader else "?"
	_tap("accept")
	await _wait_idle(90)
	_check(leader_look == "pollo", "Crispo's Bello Monte leader is Pollo")
	m = await _go("bello_monte", Vector2i(14, 23), "up")
	_check(m.npcs.has(Vector2i(16, 6)), "Rubén waits outside for a fight when you're not Pollo")
	_check(GameState.flag("badge_bellomonte"), "beat Bello Monte's leader (%s) and got the chapa" % leader_look)

	# La Perra que Llora: El Portu's licorería sells the same things.
	m = await _go("bodega_bellomonte", Vector2i(5, 6), "up")
	_check(m.data.get("shop_style", "") == "licor" and m.npcs.has(Vector2i(9, 5)),
			"Bello Monte's shop is the licorería, with its crying dog")
	# Its sign out front reads (it used to sit half under the building).
	m = await _go("bello_monte", Vector2i(20, 20), "up")
	_tap("accept")
	for i in 30:
		await get_tree().process_frame
	_check("Perra" in Dialog._text.text, "the licorería sign reads (%s)" % Dialog._text.text.left(30))
	await _wait_idle()
	# So does what's left of Primitivo's bridge on Route 2.
	m = await _go("route2", Vector2i(4, 10), "up")
	_tap("accept")
	for i in 30:
		await get_tree().process_frame
	_check(Dialog._text.text.begins_with("«Puente") or Dialog._text.text.begins_with("Alguien"), "the bridge sign reads (%s)" % Dialog._text.text.left(30))
	await _wait_idle()

	# Route 3: Bello Monte's road north needs its chapa; then the night savanna,
	# where the Silbón whistles the first time.
	GameState.flags.erase("badge_bellomonte")
	m = await _go("bello_monte", Vector2i(24, 1), "up")
	_check(m.tile(Vector2i(24, 0)) == "R", "Bello Monte: the road north is closed without the chapa")
	GameState.set_flag("badge_bellomonte")
	GameState.curses.clear()
	m = await _go("bello_monte", Vector2i(24, 1), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("route3")
	_check(m.id == "route3" and m.data.get("night", false) and GameState.flag("route3_visited"),
			"Route 3: the night savanna, and the Silbón whistled (cursed: %s)" % Relics.has_curse("silbon"))
	m = await _go("bello_monte", Vector2i(14, 23), "up")
	_check(_tinted(m), "after the whistle, night falls on the whole world (Bello Monte)")
	m = await _go("heal_center_bellomonte", Vector2i(5, 4), "up")
	_check(not _tinted(m), "indoors stays lit at night")

	# The Sayona always comes for whoever flirted with Lubinoso.
	GameState.set_flag("flirted_lubinoso")
	GameState.curses.clear()
	m = await _go("route3", Vector2i(7, 13), "up")
	await _hold("move_up", 0.3)
	await _wait_idle()
	_check(Relics.has_curse("sayona"), "the Sayona curses whoever flirted with Lubinoso")
	GameState.curses.clear()
	m = await _go("route3", Vector2i(7, 13), "up")
	await _hold("move_up", 0.3)
	await _wait_idle()
	_check(not Relics.has_curse("sayona"), "once met, the Sayona doesn't come back")

	# Rafa, the perrocalientero: a blessing stand.
	m = await _go("route3", Vector2i(6, 17), "left")
	choice_queue = [0]
	_tap("accept")
	await _wait_idle()
	_check(GameState.flag("stand_route3"), "Rafa's stand gives a blessing")
	choice_queue.clear()

	# Jhosttyn, el Cuatrico: with a curse on you, his door opens and he plays it away.
	Relics.add_curse("silbon")
	var cuatro: Vector2i = _thing_cell("los_proceres", "door_cuatro")
	m = await _go("los_proceres", cuatro + Vector2i.DOWN, "up")
	_tap("accept")
	await _wait_idle()
	_check(GameState.curses.is_empty(), "Jhosttyn plays the curse away")

	# La Mata del Diablo: the Devil blocks the only gap; beat him and it dawns.
	m = await _go("mata_diablo", Vector2i(9, 7), "up")
	_check(m.npcs.has(Vector2i(9, 6)) and m.is_blocked(Vector2i(10, 6)), "the Devil stands in the only gap of the hedge")
	GameState.party[0] = Monster.create("alpha", 60)
	GameState.relics.clear()
	_tap("accept")
	m = await _wait_for_map("mata_diablo", m)
	_check(GameState.flag("beat_diablo") and GameState.relics.has("florentino"), "beat the Devil, got the Copla de Florentino")
	_check(not m.npcs.has(Vector2i(9, 6)) and not m.data.get("night", true), "at dawn the Devil is gone and the clearing is daytime")
	m = await _go("route3", Vector2i(12, 26), "up")
	_check(not m.data.get("night", true), "the savanna stays daytime after the Devil")
	m = await _go("bello_monte", Vector2i(14, 23), "up")
	_check(not _tinted(m), "after the dawn, the whole world is daytime again")

	# Route 4: up the mountain from the Devil's clearing.
	m = await _go("mata_diablo", Vector2i(9, 1), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("route4")
	_check(m.id == "route4", "past the Devil's clearing, the road climbs to Route 4")
	m = await _go("route4", Vector2i(13, 25), "right")
	_tap("accept")
	await _wait_idle()
	_check(GameState.flag("route4_viejo"), "the Viejo pajúo doesn't believe you fought the Devil")
	GameState.party[0].hp = 1
	m = await _go("route4", Vector2i(3, 24), "down")
	_tap("accept")
	await _wait_idle()
	_check(GameState.party[0].hp == GameState.party[0].max_hp(), "the mountain spring heals your team")
	m = await _go("route4", Vector2i(20, 15), "right")
	choice_queue = [0]
	_tap("accept")
	await _wait_idle()
	_check(GameState.flag("stand_route4"), "the cachapera's stand gives a blessing")
	choice_queue.clear()
	m = await _go("route4", Vector2i(7, 1), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("el_progreso")
	_check(m.id == "el_progreso" and GameState.flag("visited_progreso"), "the top of Route 4 leads to El Progreso")

	# El Progreso: its Centro is the new respawn point; the leader is Crispo
	# (Manuel when you play Crispo).
	m = await _go("heal_center_progreso", Vector2i(5, 4), "up")
	_check(GameState.respawn.map == "heal_center_progreso", "El Progreso's Centro is the new respawn point")
	m = await _go("gym_progreso", Vector2i(5, 8), "up")
	var leader3: Node = m.npcs.values()[0] if m.npcs.size() > 0 else null
	_check(leader3 != null and leader3.get_meta("look") == Data.leaders_for(GameState.player_id)[2],
			"El Progreso's leader is %s" % (leader3.get_meta("look") if leader3 else "?"))
	GameState.party[0] = Monster.create("alpha", 60)
	m = await _go("gym_progreso", Vector2i(5, 3), "up")
	_tap("accept")
	await _wait_idle(90)
	_check(GameState.flag("badge_progreso"), "beat El Progreso's leader and got the chapa")

	# The CDI line: the last one in line just talks, no curse.
	GameState.curses.clear()
	m = await _go("el_progreso", Vector2i(21, 12), "right")
	_tap("accept")
	await _wait_idle()
	_check(GameState.curses.is_empty() and not Dialog.active, "the last one in the CDI line just talks")

	# Fe y Alegría: El Progreso's school gate leads in; the front entrance goes
	# through to the back hallway; the street gate leads back out.
	m = await _go("el_progreso", Vector2i(6, 11), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("fe_y_alegria")
	_check(m.id == "fe_y_alegria", "El Progreso's school gate leads to Fe y Alegría")
	m = await _go("fe_y_alegria", Vector2i(24, 32), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("fe_y_alegria")
	_check(m.player.cell == Vector2i(24, 26), "the school's entrance leads through to the back hallway")
	# Ana's cantina: the combo (Bs. 25) heals half on the spot.
	m = await _go("fe_y_alegria", Vector2i(17, 25), "up")
	GameState.money = 100
	var hungry: Monster = GameState.party[0]
	hungry.hp = 1
	choice_queue = [0, 3]
	_tap("accept")
	await _wait_idle()
	choice_queue.clear()
	_check(GameState.money == 75 and hungry.hp == 1 + hungry.max_hp() / 2,
			"Ana's combo costs Bs. 25 and heals half (money %d, hp %d)" % [GameState.money, hungry.hp])
	hungry.heal()

	# The cancha tournament: one round per talk with Jesús el malo, then Yisu
	# el bueno? gives the Canaima.
	for id in Events.TOURNAMENT:
		GameState.set_flag("fya_beat_" + id)
	var last_rival: String = Events.TOURNAMENT.filter(func(id): return id != GameState.player_id)[-1]
	GameState.set_flag("fya_beat_" + last_rival, false)
	GameState.party[0].heal()
	m = await _go("fe_y_alegria", Vector2i(26, 14), "up")
	choice_queue = [0]
	_tap("accept")
	await _wait_idle(90)
	choice_queue.clear()
	_check(GameState.flag("fya_beat_" + last_rival), "won a cancha tournament round against " + last_rival)
	GameState.party[0].heal()
	m = await _go("fe_y_alegria", Vector2i(22, 14), "up")
	_tap("accept")
	await _wait_idle(90)
	_check(GameState.flag("fya_champion") and "canaima" in GameState.relics,
			"beat Yisu el bueno? and got the Canaima (champion %s, relics %s, at %s)" % [
			GameState.flag("fya_champion"), GameState.relics, _map().player.cell])
	GameState.party[0].heal()
	m = await _go("fe_y_alegria", Vector2i(24, 36), "down")
	await _hold("move_down", 0.4)
	m = await _wait_for_map("el_progreso")
	_check(m.id == "el_progreso", "the school's street gate leads back to El Progreso")
	GameState.flags.erase("badge_progreso")
	m = await _go("el_progreso", Vector2i(24, 1), "up")
	_check(m.tile(Vector2i(24, 0)) == "R", "El Progreso: the road north is closed without the chapa")
	GameState.set_flag("badge_progreso")
	m = await _go("el_progreso", Vector2i(24, 1), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("route5")
	_check(m.id == "route5", "with the chapa, El Progreso leads up to Route 5")
	m = await _go("route5", Vector2i(18, 16), "right")
	choice_queue = [0]
	_tap("accept")
	await _wait_idle()
	_check(GameState.flag("stand_route5"), "the fresas con crema stand gives a blessing")
	choice_queue.clear()
	m = await _go("route5", Vector2i(12, 1), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("el_tunel")
	_check(m.id == "el_tunel" and _tinted(m), "the top of Route 5 is El Túnel, and it's dark")
	# G8 Land: the tunnel opens onto Lomas del Viento, which drops into San
	# Cristóbal; the city has El G8's house, Farmatodo, the colector and the
	# road up to the Chorro del Indio.
	m = await _go("el_tunel", Vector2i(4, 1), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("lomas_del_viento")
	_check(m.id == "lomas_del_viento" and GameState.flag("visited_lomas"), "past the tunnel is Lomas del Viento")
	m = await _go("lomas_del_viento", Vector2i(14, 1), "up")
	await _hold("move_up", 0.4)
	m = await _wait_for_map("san_cristobal")
	_check(m.id == "san_cristobal" and GameState.flag("visited_sancristobal"), "Lomas del Viento leads into San Cristóbal")
	_check(Data.leaders_for("pollo")[3] == "g8" and Data.leaders_for("g8")[3] == "jorge",
			"El G8 leads G8 Land; Jorge stands in when you play him")
	for door in [[Vector2i(7, 28), "gym_sancristobal"], [Vector2i(31, 28), "farmatodo"],
			[Vector2i(13, 28), "heal_center_sancristobal"], [Vector2i(22, 1), "chorro_del_indio"]]:
		m = await _go("san_cristobal", door[0], "up")
		await _hold("move_up", 0.4)
		m = await _wait_for_map(door[1])
		_check(m.id == door[1], "San Cristóbal leads to " + door[1])
	m = await _go("gym_sancristobal", Vector2i(5, 8), "up")
	# (Playing as El G8 here: his brother Jorge leads, and the bus is free.)
	_check(GameState.player_id == "g8" and m.npcs.values().any(func(a): return a.get_meta("look") == "jorge"),
			"Jorge waits in Qta. Paraíso when you play El G8")
	# The colector takes you back down to El Progreso; El G8 rides free.
	GameState.money = 100
	var stops := Events.BUS_STOPS.filter(func(st): return GameState.flag(st[2]))
	var progreso := stops.map(func(st): return st[0]).find("el_progreso")
	m = await _go("san_cristobal", Vector2i(36, 28), "up")
	choice_queue = [progreso]
	_tap("accept")
	m = await _wait_for_map("el_progreso")
	choice_queue.clear()
	_check(m.id == "el_progreso" and GameState.money == 100 and m.player.cell == Events.bus_stop_cell("el_progreso"),
			"the colector drops El G8 at El Progreso for free (money %d, at %s)" % [GameState.money, m.player.cell])

	# El apagón on Route 1: with a lucky roll the power goes out (once per save).
	m = await _go("route1", Vector2i(10, 17), "up")
	GameState.flags.erase("apagon_route1")
	GameState.curses.clear()
	var r := RandomNumberGenerator.new()
	for seed_ in 200:
		r.seed = seed_
		if r.randf() < Events.APAGON_CHANCE:
			break
	m.rng.seed = r.seed
	await Events.route1_enter(m, null)
	_check(Relics.has_curse("apagon") and GameState.flag("apagon_route1"), "Route 1: the power went out (apagón)")
	await Events.route1_enter(m, null)
	_check(GameState.curses.size() == 1, "the apagón only happens once")
