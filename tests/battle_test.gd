extends Node
## Headless tests for data + battle rules. Run:
##   godot --headless --path . res://tests/battle_test.tscn

var _failures := 0


func _ready() -> void:
	_test_data()
	_test_types()
	_test_wild_battle()
	_test_catch()
	_test_trainer_battle_and_xp()
	_test_relics()
	_test_status()
	_test_curses()
	_test_traits()
	_test_save_roundtrip()
	print("RESULT: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
	get_tree().quit(1 if _failures else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures += 1


func _rng(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r


func _test_data() -> void:
	var missing := []
	for id in Data.species_db:
		for entry in Data.species(id).learnset:
			if Data.move(entry[1]).is_empty():
				missing.append("%s:%s" % [id, entry[1]])
		var evo: Dictionary = Data.species(id).get("evolves", {})
		if not evo.is_empty() and Data.species(evo.into).is_empty():
			missing.append("%s evolves into %s" % [id, evo.into])
	_check(missing.is_empty(), "every learnset move and evolution exists %s" % [missing])
	for c in Data.CHARACTERS:
		_check(not Data.species(Data.CHARACTERS[c].pet).is_empty(), "pet of %s exists" % c)
	for c in Data.leaders_for("") + Data.STAND_INS.values():
		for tier in Data.trainers.leaders[c].tiers:
			for entry in tier:
				_check(not Data.species(entry[0]).is_empty(), "leader %s species %s exists" % [c, entry[0]])
	var m := Monster.create("gigi", 5)
	_check(m.moves == ["shove", "glare", "zoomies"], "Gigi lv5 moves %s" % [m.moves])
	_check(m.hp == m.max_hp() and m.max_hp() > 0, "fresh monster has full HP")


func _test_types() -> void:
	_check(Data.effectiveness("water", ["fire"]) == 2.0, "water > fire")
	_check(Data.effectiveness("fire", ["water"]) == 0.5, "fire < water")
	_check(Data.effectiveness("volt", ["water", "wind"]) == 4.0, "volt vs water/wind = 4x")
	_check(Data.effectiveness("earth", ["water", "earth"]) == 0.5, "earth vs Cleopatra = 0.5x")


func _test_wild_battle() -> void:
	GameState.new_game("liandro", 1)
	var b := BattleEngine.wild("pelusin", 3, _rng(1))
	var ev := b.start()
	_check(ev.size() >= 2 and ev[0].anim == "foe_enter" and ev[1].anim == "player_enter", "wild start events")
	var turns := 0
	while b.outcome == BattleEngine.Outcome.ONGOING and turns < 30:
		b.use_move(0)
		turns += 1
	_check(b.outcome == BattleEngine.Outcome.WON, "Gigi lv5 beats Pelusín lv3 (%d turns)" % turns)
	_check(GameState.party[0].xp > Monster.xp_for_level(5), "XP gained")
	_check(GameState.dex_seen.has("pelusin"), "Pelusín marked seen")
	var ran := BattleEngine.wild("pelusin", 3, _rng(2))
	ran.run()
	_check(ran.outcome == BattleEngine.Outcome.RAN, "can run from wild")


func _test_catch() -> void:
	GameState.new_game("pollo", 1)
	GameState.party[0] = Monster.create("cleo", 30)
	GameState.bag.ball = 50
	var b := BattleEngine.wild("pelusin", 3, _rng(3))
	b.start()
	var tries := 0
	while b.outcome == BattleEngine.Outcome.ONGOING and tries < 40:
		b.throw_ball()
		tries += 1
	_check(b.outcome == BattleEngine.Outcome.CAUGHT, "caught Pelusín in %d throws (outcome %d)" % [tries, b.outcome])
	_check(GameState.party.size() == 2 and GameState.party[1].species_id == "pelusin", "Pelusín joined the party")
	var t := BattleEngine.against({"name": "X", "team": [["conocan", 5]], "reward": 10}, _rng(4))
	var ev := t.throw_ball()
	_check(t.outcome == BattleEngine.Outcome.ONGOING and ev.size() == 1, "can't catch a trainer's Puchamon")

	# With a full team, a catch goes to the PC box.
	while GameState.party.size() < GameState.MAX_PARTY:
		GameState.party.append(Monster.create("pelusin", 2))
	GameState.box.clear()
	GameState.add_item("ball", 20)
	var full := BattleEngine.wild("piedrolo", 2, _rng(11))
	full.start()
	var throws := 0
	var events: Array = []
	while full.outcome == BattleEngine.Outcome.ONGOING and throws < 20:
		events = full.throw_ball()
		throws += 1
	_check(GameState.box.size() == 1 and GameState.party.size() == GameState.MAX_PARTY, "full team: the catch goes to the PC")
	_check(events.any(func(e): return e.text == tr("SENT_TO_PC").format({"name": "Piedrolo"})), "full team: says it went to the PC")


func _test_trainer_battle_and_xp() -> void:
	GameState.new_game("crispo", 1)
	GameState.party[0] = Monster.create("crisportuga", 15)
	GameState.party[0].xp = Monster.xp_for_level(16) - 10
	var money := GameState.money
	var leader: String = Data.leaders_for("crispo")[0]
	var b := BattleEngine.against({"name": "Ziu-Ling", "team": Data.leader_team(leader, 0), "reward": 400}, _rng(5))
	b.start()
	var turns := 0
	while b.outcome == BattleEngine.Outcome.ONGOING and turns < 60:
		if b.needs_switch:
			break
		b.use_move(GameState.party[0].moves.size() - 1)
		turns += 1
	_check(b.outcome == BattleEngine.Outcome.WON, "lv15 Crisportuga beats leader %s (%d turns)" % [leader, turns])
	_check(GameState.money == money + 400, "leader reward paid")
	_check(GameState.party[0].species_id == "crisportanque", "Crisportuga evolved at 16 (now %s lv%d)"
			% [GameState.party[0].species_id, GameState.party[0].level])

	# A trainer with a taunt says it when you lose.
	GameState.new_game("crispo", 1)
	GameState.party[0] = Monster.create("crisportuga", 2)
	b = BattleEngine.against({"name": "Muchacha", "team": [["alpha", 40]], "reward": 0, "taunt": "no llevas level"}, _rng(5))
	var texts: Array = b.start().map(func(e): return e.text)
	turns = 0
	while b.outcome == BattleEngine.Outcome.ONGOING and turns < 20 and not b.needs_switch:
		texts.append_array(b.use_move(0).map(func(e): return e.text))
		turns += 1
	_check(b.outcome == BattleEngine.Outcome.LOST and texts.any(func(t): return "no llevas level" in t),
			"a trainer's taunt shows when you lose")


func _test_relics() -> void:
	GameState.new_game("crispo", 1)
	var before := Relics.speed_multiplier()
	Relics.pick("crispo_phone")
	_check(is_equal_approx(Relics.speed_multiplier(), before * 0.8), "Crispo's phone slows you")
	_check(is_equal_approx(Relics.damage_multiplier("volt"), 1.2), "Crispo's phone boosts volt")
	Relics.pick("cachicamo")
	_check(is_equal_approx(Relics.crit_chance(0.0625), 0.3625), "cachicamo adds 30% crit")
	_check(Relics.crit_multiplier(1.5) == 2.0, "cachicamo crits do 2x")
	var lv := GameState.party[0].level
	var lines := Relics.pick("pumagas")
	_check(GameState.party[0].level == lv + 1 and lines.size() == 1, "Pumagás levels up")
	_check(not Relics.has("pumagas"), "Pumagás is instant, not carried")
	Relics.pick("arepa")
	Relics.pick("toche")
	_check(GameState.relics.size() == Relics.MAX_BLESSINGS, "only 3 blessings carried")


func _test_status() -> void:
	# Plumazo's Hora del Chinchorro puts the foe to sleep; asleep it can't hit back.
	GameState.new_game("liandro", 1)
	GameState.party[0] = Monster.create("plumazo", 6)
	GameState.party[0].moves = ["chinchorro", "gust"]
	var b := BattleEngine.wild("pelusin", 6, _rng(1))
	b.start()
	var tries := 0
	while b.foe().status != "sleep" and tries < 10:
		b.use_move(0)
		tries += 1
	_check(b.foe().status == "sleep" and b.foe().sleep_turns >= 0, "Chinchorro puts the foe to sleep (%d tries)" % tries)
	var hp := GameState.party[0].hp
	var ev := b.use_move(1)
	_check(GameState.party[0].hp == hp or b.foe().status == "", "a sleeping foe doesn't attack")
	_check(ev.any(func(e): return e.text != "" and (e.text.contains("dormido") or e.text.contains("asleep") or e.text.contains("despert") or e.text.contains("woke"))),
			"sleep shows a message")

	# Poison hurts at the end of the turn; Remedio cures it.
	GameState.new_game("crispo", 1)
	var m: Monster = GameState.party[0]
	m.status = "poison"
	var poisoned := BattleEngine.wild("piedrolo", 3, _rng(2))
	poisoned.start()
	m.moves = ["harden"]
	var before := m.hp
	poisoned.use_move(0)
	_check(m.hp < before, "poison hurts at end of turn (%d -> %d)" % [before, m.hp])
	GameState.add_item("remedy", 1)
	poisoned.use_remedy()
	_check(m.status == "", "Remedio cures the status")
	_check(GameState.item_count("remedy") == 1, "Remedio used up (1 from the start bag left)")

	# Immunities and one status at a time.
	GameState.new_game("g8", 1)
	var volt := BattleEngine.wild("voltilla", 5, _rng(3))
	volt.start()
	GameState.party[0].moves = ["shove"]
	var ev2: Array = []
	volt._inflict("foe", "paralysis", ev2, true)
	_check(volt.foe().status == "", "Voltio types can't be paralyzed")
	volt._inflict("foe", "burn", ev2, true)
	volt._inflict("foe", "poison", ev2, true)
	_check(volt.foe().status == "burn", "only one status at a time")
	m = GameState.party[0]
	m.status = "burn"
	GameState.heal_party()
	_check(m.status == "", "healing at the Center clears status")
	m.status = "paralysis"
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	_check(Monster.from_dict(saved).status == "paralysis", "status is saved")


func _test_curses() -> void:
	# El apagón: Voltio moves fail on turn 1 only; Espanto gets +20%.
	GameState.new_game("g8", 1)
	Relics.add_curse("apagon")
	GameState.party[0] = Monster.create("voltilla", 8)
	GameState.party[0].moves = ["zap"]
	var b := BattleEngine.wild("pelusin", 3, _rng(4))
	b.start()
	var ev := b.use_move(0)
	_check(ev.any(func(e): return e.text == tr("APAGON_FAIL")), "apagón: Voltio fails on turn 1")
	ev = b.use_move(0)
	_check(not ev.any(func(e): return e.text == tr("APAGON_FAIL")), "apagón: works again on turn 2")
	_check(is_equal_approx(Relics.damage_multiplier("spooky"), 1.2), "apagón: Espanto +20%")
	Relics.battle_finished(true)
	_check(Relics.has_curse("apagon"), "apagón lasts 2 battles")
	Relics.battle_finished(true)
	_check(not Relics.has_curse("apagon"), "apagón ends after 2 battles")

	# La cola de la gasolina: last on turn 1, then a full tank (+10% speed).
	GameState.new_game("crispo", 1)
	Relics.add_curse("gasolina")
	GameState.party[0] = Monster.create("crisportuga", 30)
	GameState.party[0].moves = ["harden"]
	b = BattleEngine.wild("pelusin", 2, _rng(5))
	b.start()
	ev = b.use_move(0)
	var first_attack := ev.filter(func(e): return e.anim in ["player_attack", "foe_attack"])
	_check(not first_attack.is_empty() and first_attack[0].anim == "foe_attack", "gasolina: you go last on turn 1")
	var lines := Relics.battle_finished(true)
	_check(Relics.has_curse("gasolina_full") and is_equal_approx(Relics.speed_multiplier(), 1.1) and lines.size() == 1,
			"gasolina: then a full tank, 10% faster")

	# El Silbón: half stats; winning flips it to +50% (and may evolve someone).
	GameState.new_game("liandro", 1)
	Relics.add_curse("silbon")
	_check(is_equal_approx(Relics.team_stat_multiplier(), 0.5), "Silbón halves your team's stats")
	Relics.battle_finished(true)
	_check(Relics.has_curse("silbon_blessing") and is_equal_approx(Relics.team_stat_multiplier(), 1.5),
			"beating the Silbón flips it to +50%")
	Relics.battle_finished(true)
	_check(GameState.curses.is_empty(), "the Silbón's reward lasts 1 battle")
	Relics.add_curse("silbon")
	Relics.battle_finished(false)
	_check(GameState.curses.is_empty() and GameState.relics.is_empty(), "losing to the Silbón just ends it")

	# La Sayona: no fleeing, +20% damage taken; win both for her blessing.
	GameState.new_game("pollo", 1)
	Relics.add_curse("sayona")
	b = BattleEngine.wild("pelusin", 3, _rng(6))
	b.start()
	b.run()
	_check(b.outcome == BattleEngine.Outcome.ONGOING, "Sayona: can't flee")
	_check(is_equal_approx(Relics.damage_taken_multiplier(), 1.2), "Sayona: +20% damage taken")
	Relics.battle_finished(true)
	Relics.battle_finished(true)
	_check(Relics.has("sayona_blessing") and GameState.curses.is_empty(), "win both and the Sayona leaves a blessing")
	Relics.add_curse("sayona")
	Relics.battle_finished(true)
	Relics.battle_finished(false)
	_check(GameState.curses.is_empty() and GameState.relics.size() == 1, "lose one and she just leaves")

	# Tizana cures the status once per battle; Bug is only offered to Liandro.
	GameState.new_game("pollo", 1)
	Relics.pick("tizana")
	GameState.party[0].status = "poison"
	GameState.party[0].moves = ["meow"]
	b = BattleEngine.wild("pelusin", 3, _rng(7))
	b.start()
	b.use_move(0)
	_check(GameState.party[0].status == "", "Tizana cures the status at the end of the turn")
	GameState.party[0].status = "poison"
	b.use_move(0)
	_check(GameState.party[0].status == "poison", "Tizana only works once per battle")
	var pool := ["bug", "arepa"]
	_check(not Relics.offer(pool, 2, _rng(8)).has("bug"), "Bug en producción isn't offered to Pollo")
	GameState.new_game("liandro", 1)
	_check(Relics.offer(pool, 2, _rng(8)).has("bug"), "Bug en producción is offered to Liandro")


func _test_traits() -> void:
	var missing := []
	for id in Data.species_db:
		var sp := Data.species(id)
		for key in ["trait", "hidden_trait"]:
			if Data.trait_data(sp.get(key, "")).is_empty():
				missing.append("%s.%s" % [id, key])
	_check(missing.is_empty(), "every species has a trait and a hidden trait %s" % [missing])

	# Ladridera (Gigi): the foe's attack drops when she comes out.
	GameState.new_game("liandro", 1)
	var b := BattleEngine.wild("pelusin", 3, _rng(21))
	b.start()
	_check(b._atk_stage.foe == -1, "Ladridera lowers the foe's attack at the start")

	# Hay que respetar (Piedrolo, hidden): Mirada Fea doesn't lower its defense.
	GameState.party[0] = Monster.create("gigi", 10)
	GameState.party[0].moves = ["glare"]
	b = BattleEngine.wild("piedrolo", 3, _rng(22))
	b.foe().hidden = true
	b.start()
	b.use_move(0)
	_check(b._def_stage.foe == 0, "Hay que respetar: nothing lowers Piedrolo's stats")

	# Siestero (Plumazo): can't be put to sleep.
	GameState.party[0] = Monster.create("plumazo", 10)
	b = BattleEngine.wild("plumazo", 3, _rng(23))
	b.foe().hidden = false
	b.start()
	var ev: Array = []
	b._inflict("foe", "sleep", ev, true)
	_check(b.foe().status == "", "Siestero: Plumazo can't fall asleep")

	# Blindado (Crisportuga, hidden): survives a knockout hit from full HP.
	GameState.party[0] = Monster.create("crisportuga", 3)
	GameState.party[0].hidden = true
	GameState.party[0].moves = ["harden"]
	b = BattleEngine.against({"name": "Test", "team": [["leondrax", 40]], "reward": 0}, _rng(24))
	b.start()
	b.use_move(0)
	_check(GameState.party[0].hp == 1, "Blindado: survives a huge hit with 1 HP (hp %d)" % GameState.party[0].hp)

	# Consentida (Gigi, hidden): heals a bit at the end of each turn.
	GameState.party[0] = Monster.create("gigi", 10)
	GameState.party[0].hidden = true
	GameState.party[0].hp = 5
	GameState.party[0].moves = ["pump_up"]
	b = BattleEngine.wild("pelusin", 2, _rng(25))
	b.start()
	# The foe sleeps through the turn so nothing else changes Gigi's HP.
	b.foe().status = "sleep"
	b.foe().sleep_turns = 3
	var turn := b.use_move(0)
	_check(GameState.party[0].hp > 5, "Consentida: HP went up (%d)" % GameState.party[0].hp)
	_check(turn.any(func(e): return e.text == tr("TRAIT_REGEN").format({"name": "Gigi", "trait": tr("TRAIT_CONSENTIDA")})),
			"Consentida heals at the end of the turn")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.party[0].to_dict()))
	_check(Monster.from_dict(saved).hidden, "the hidden trait is saved")

	# Rare colors: some wild ones are rare and announce it with a sparkle.
	var rare_b: BattleEngine = null
	for seed_ in 2000:
		var test_b := BattleEngine.wild("pelusin", 3, _rng(seed_))
		if test_b.foe().rare:
			rare_b = test_b
			break
	_check(rare_b != null, "some wild Puchamon are rare")
	if rare_b:
		var start_ev := rare_b.start()
		_check(start_ev.any(func(e): return e.anim == "rare_sparkle"), "a rare one sparkles when it shows up")
		_check(Data.rare_texture("pelusin", "front") != Data.creature_texture("pelusin", "front"), "rare sprite is a different texture")
	var r := Monster.create("gigi", 5)
	r.rare = true
	_check(Monster.from_dict(JSON.parse_string(JSON.stringify(r.to_dict()))).rare, "rare color is saved")


func _test_save_roundtrip() -> void:
	GameState.new_game("g8", 1)
	GameState.party[0].hp = 3
	GameState.set_flag("test", true)
	var d := GameState.to_dict()
	var json: Dictionary = JSON.parse_string(JSON.stringify(d))
	GameState.new_game("pollo", 1)
	GameState.from_dict(json)
	_check(GameState.player_id == "g8" and GameState.party[0].species_id == "willy", "save keeps player and party")
	_check(GameState.party[0].hp == 3 and GameState.flag("test"), "save keeps HP and flags")
