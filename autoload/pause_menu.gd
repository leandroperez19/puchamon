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
	return "★" if GameState.flag("badge_proceres") else "☆"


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


func _show_party() -> void:
	var lines := []
	for m in GameState.party:
		var types := ", ".join(m.types().map(func(t): return tr("TYPE_" + t.to_upper())))
		var status := "  " + tr("STATUS_TAG_" + m.status.to_upper()) if m.status != "" else ""
		lines.append("%s  %s %d  %s %d/%d  (%s)%s" % [m.display_name(), tr("LV"), m.level, tr("HP"), m.hp, m.max_hp(), types, status])
	# Three per box so it fits on screen.
	for start in range(0, lines.size(), 3):
		await Dialog.say("\n".join(lines.slice(start, start + 3)))


func _show_blessings() -> void:
	if GameState.relics.is_empty() and GameState.curses.is_empty():
		await Dialog.say("NO_BLESSINGS")
		return
	for id in GameState.relics:
		await Dialog.say("%s: %s" % [tr("RELIC_" + id.to_upper()), Dialog.line("RELIC_%s_DESC" % id.to_upper())])
	for c in GameState.curses:
		await Dialog.say("%s (%s): %s" % [tr("RELIC_" + c.id.to_upper()),
				tr("CURSE_BATTLES_LEFT").format({"n": c.battles}), Dialog.line("RELIC_%s_DESC" % c.id.to_upper())])
