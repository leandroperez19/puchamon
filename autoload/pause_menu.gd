extends Node
## The in-game menu (C/Tab on PC, ≡ button on the phone): team, Puchadex,
## blessings, save, language, quit to title. Built on Dialog so it works with touch too.

const TITLE_SCENE := "res://scenes/title/title.tscn"
## The debug "curse me" option goes through these in order.
const DEBUG_CURSES := ["apagon", "gasolina", "silbon", "sayona"]


func open(_map: Node) -> void:
	while true:
		var prompt := "%s   ·   %s" % [tr("MONEY").format({"money": GameState.money}), _badges()]
		var items := ["MENU_PARTY", "MENU_DEX", "MENU_BLESSINGS", "MENU_SAVE", "MENU_LANGUAGE", "MENU_TITLE"]
		# Test builds (the debug APK, running from the editor) get a shortcut
		# for trying evolutions.
		if OS.is_debug_build():
			items.append("MENU_DEBUG_LEVEL")
			items.append("MENU_DEBUG_CURSE")
		items.append("MENU_CLOSE")
		var i: int = await Dialog.choose(items, prompt, "", "", items.size() - 1)
		match items[i]:
			"MENU_PARTY":
				await _show_party()
			"MENU_DEX":
				await Puchadex.open(self)
			"MENU_BLESSINGS":
				await _show_blessings()
			"MENU_SAVE":
				SaveManager.save(GameState.slot)
				await Dialog.say("SAVED")
				return
			"MENU_LANGUAGE":
				Settings.set_locale("en" if Settings.locale == "es" else "es")
			"MENU_TITLE":
				SaveManager.save(GameState.slot)
				SceneRouter.go_to(TITLE_SCENE)
				return
			"MENU_DEBUG_LEVEL":
				await _debug_almost_evolve()
			"MENU_DEBUG_CURSE":
				var cid: String = DEBUG_CURSES[GameState.curses.size() % DEBUG_CURSES.size()]
				Relics.add_curse(cid)
				await Dialog.say("CURSE_GOT", "", "", {"name": tr("RELIC_" + cid.to_upper())})
			_:
				return


func _badges() -> String:
	return "".join(GameState.BADGES.map(func(b): return "★" if GameState.flag(b) else "☆"))


## Puts the lead creature one XP point before the level it evolves at (or +5
## levels if it doesn't evolve), so the next win plays the real evolution.
func _debug_almost_evolve() -> void:
	var m: Monster = GameState.party[0]
	var evo := m.evolution()
	var target: int = int(evo.level) - 1 if not evo.is_empty() and m.level < int(evo.level) else m.level + 5
	while m.level < target:
		m.level_up()
	m.xp = Monster.xp_for_level(m.level + 1) - 1
	m.moves = m.moves_at(m.level)
	m.heal()
	await Dialog.say("DEBUG_LEVELED", "", "", {"name": m.display_name(), "level": m.level})


## Team list: pick a Puchamon to put it first (it starts the battles) or see its data.
func _show_party() -> void:
	while true:
		var party := GameState.party
		var labels := party.map(_party_label)
		labels.append("BACK")
		var i: int = await Dialog.choose(labels, "PARTY_PROMPT", "", "", labels.size() - 1)
		if i >= party.size():
			return
		var m: Monster = party[i]
		var j: int = await Dialog.choose(["PARTY_MAKE_FIRST", "PARTY_INFO", "BACK"], "", "", "", 2)
		match j:
			0:
				if i == 0:
					await Dialog.say("PARTY_ALREADY_FIRST", "", "", {"name": m.display_name()})
				else:
					party.remove_at(i)
					party.insert(0, m)
					await Dialog.say("PARTY_NOW_FIRST", "", "", {"name": m.display_name()})
			1:
				await _show_info(m)


func _party_label(m: Monster) -> String:
	var status := "  " + tr("STATUS_TAG_" + m.status.to_upper()) if m.status != "" else ""
	return "%s%s  %s %d  %s %d/%d%s" % [m.display_name(), " ✦" if m.rare else "", tr("LV"), m.level, tr("HP"), m.hp, m.max_hp(), status]


func _show_info(m: Monster) -> void:
	var types := ", ".join(m.types().map(func(t): return tr("TYPE_" + t.to_upper())))
	var moves := ", ".join(m.moves.map(func(mv): return tr("MOVE_" + mv.to_upper())))
	var trait_key := "TRAIT_" + m.trait_id().to_upper()
	var trait_line := "%s: %s%s. %s" % [tr("TRAIT"), tr(trait_key), " ★" if m.hidden else "", tr(trait_key + "_DESC")]
	await Dialog.say("%s  (%s)\n%s: %s\n%s" % [_party_label(m), types, tr("MOVES"), moves, trait_line])


func _show_blessings() -> void:
	if GameState.relics.is_empty() and GameState.curses.is_empty():
		await Dialog.say("NO_BLESSINGS")
		return
	for id in GameState.relics:
		await Dialog.say("%s: %s" % [tr("RELIC_" + id.to_upper()), Dialog.line("RELIC_%s_DESC" % id.to_upper())])
	for c in GameState.curses:
		await Dialog.say("%s (%s): %s" % [tr("RELIC_" + c.id.to_upper()),
				tr("CURSE_BATTLES_LEFT").format({"n": c.battles}), Dialog.line("RELIC_%s_DESC" % c.id.to_upper())])
