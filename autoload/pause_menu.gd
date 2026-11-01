extends Node
## The in-game menu (C/Tab on PC, ≡ button on the phone): team, blessings,
## save, language, quit to title. Built on Dialog so it works with touch too.

const TITLE_SCENE := "res://scenes/title/title.tscn"


func open(_map: Node) -> void:
	while true:
		var prompt := "%s   ·   %s" % [tr("MONEY").format({"money": GameState.money}), _badges()]
		var i: int = await Dialog.choose(
				["MENU_PARTY", "MENU_BLESSINGS", "MENU_SAVE", "MENU_LANGUAGE", "MENU_TITLE", "MENU_CLOSE"],
				prompt, "", "", 5)
		match i:
			0:
				await _show_party()
			1:
				await _show_blessings()
			2:
				SaveManager.save(GameState.slot)
				await Dialog.say("SAVED")
				return
			3:
				Settings.set_locale("en" if Settings.locale == "es" else "es")
			4:
				SaveManager.save(GameState.slot)
				SceneRouter.go_to(TITLE_SCENE)
				return
			_:
				return


func _badges() -> String:
	return "★" if GameState.flag("badge_proceres") else "☆"


func _show_party() -> void:
	var lines := []
	for m in GameState.party:
		var types := ", ".join(m.types().map(func(t): return tr("TYPE_" + t.to_upper())))
		lines.append("%s  %s %d  %s %d/%d  (%s)" % [m.display_name(), tr("LV"), m.level, tr("HP"), m.hp, m.max_hp(), types])
	# Three per box so it fits on screen.
	for start in range(0, lines.size(), 3):
		await Dialog.say("\n".join(lines.slice(start, start + 3)))


func _show_blessings() -> void:
	if GameState.relics.is_empty():
		await Dialog.say("NO_BLESSINGS")
		return
	for id in GameState.relics:
		await Dialog.say("%s: %s" % [tr("RELIC_" + id.to_upper()), Dialog.line("RELIC_%s_DESC" % id.to_upper())])
