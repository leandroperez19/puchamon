extends Node
## Story and NPC logic. Maps name an event ("nurse", "gym_leader"...) and the
## map runs it here as a function: func <event>(map: WorldMap, npc: Actor).
## Lines come from data/translations.csv through Dialog.line(), so a key like
## "NURSE_FLIRT_REPLY.crispo" automatically replaces "NURSE_FLIRT_REPLY" when
## you play Crispo.

const STAND_POOL := ["pumagas", "mango", "cachicamo", "crispo_phone", "arepa", "toche", "tizana", "bug"]
## Chance that the power goes out the first times you walk into Route 1.
const APAGON_CHANCE := 0.15


## True while the map an event started on is still the live one. Events
## check it after anything slow, since a blackout can swap the map mid-event.
static func alive(map: WorldMap) -> bool:
	return is_instance_valid(map) and map.is_inside_tree() and not SceneRouter.is_busy()


func run(event_id: String, map: WorldMap, npc: Actor = null) -> void:
	if event_id == "" or not has_method(event_id):
		push_warning("Unknown event: " + event_id)
		return
	await call(event_id, map, npc)


# ---------------------------------------------------------------- Los Próceres

func town_enter(_map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("intro_done"):
		return
	GameState.set_flag("intro_done")
	var pet: Monster = GameState.party[0]
	await Dialog.say("INTRO_1")
	await Dialog.say("INTRO_2", GameState.player_id, "happy")
	await Dialog.say("PET_JOINS", "", "", {"pet": pet.display_name()})
	await Dialog.say("INTRO_3")
	SaveManager.autosave()


func npc_lady(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("NPC_LADY", "neighbor")


func npc_oldman(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("NPC_OLDMAN", "oldman", "happy")


func sign_town(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_TOWN")


func sign_bust(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_BUST")


func sign_center(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_CENTER")


func sign_gym(_map: WorldMap, _npc: Actor) -> void:
	var leader: String = Data.leaders_for(GameState.player_id)[0]
	await Dialog.say("SIGN_GYM", "", "", {"leader": tr(Data.CHARACTERS[leader].name_key)})


func door_locked(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("DOOR_LOCKED")


## The house by the start: a nod to a friend who plays cuatro in the orchestra.
func door_cuatro(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("DOOR_CUATRO")


# ---------------------------------------------------------------- Route 1

## Walking into Route 1: sometimes the power goes out (El apagón curse), once per save.
func route1_enter(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("apagon_route1") or map.rng.randf() >= APAGON_CHANCE:
		return
	GameState.set_flag("apagon_route1")
	Audio.stop_music_scratch()
	await Dialog.say("APAGON_EVENT")
	Relics.add_curse("apagon")
	await Dialog.say("CURSE_GOT", "", "", {"name": tr("RELIC_APAGON")})
	await Dialog.say("RELIC_APAGON_DESC")
	Audio.play_music(map.data.get("music", ""))

func sign_route1(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_ROUTE1")


func roadblock(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("ROADBLOCK")


func route1_kid(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("beat_route1_kid"):
		await Dialog.say("KID_AFTER", "kid", "crying")
		return
	await Dialog.say("KID_INTRO", "kid", "happy")
	var trainer: Dictionary = Data.trainers.trainers.route1_kid.duplicate()
	trainer.name = tr("NAME_KID")
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, "kid")
	if outcome == BattleEngine.Outcome.WON:
		GameState.set_flag("beat_route1_kid")
		await Dialog.say("KID_AFTER", "kid", "crying")


## Bonaldes, "cabeza e' bloque", and his Piedrolo. You tease him; he asks for
## respect and offers a gentlemanly battle, which you can skip.
func bonaldes(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("beat_bonaldes"):
		await Dialog.say("BONALDES_AFTER", "bonaldes")
		return
	await Dialog.say("BONALDES_TEASE", GameState.player_id)
	await Dialog.say("BONALDES_RESPECT", "bonaldes", "serious")
	var choice: int = await Dialog.choose(["BONALDES_FIGHT", "BONALDES_PASS"], "BONALDES_OFFER", "bonaldes", "", 1)
	if choice == 1:
		await Dialog.say("BONALDES_DECLINE", "bonaldes", "happy")
		return
	var trainer: Dictionary = Data.trainers.trainers.bonaldes.duplicate()
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, "bonaldes")
	if outcome == BattleEngine.Outcome.WON:
		GameState.set_flag("beat_bonaldes")
		await Dialog.say("BONALDES_WIN", "bonaldes", "happy")


## Blessing spot: pick 1 of 3 (plan 2.4). Once per save.
func arepa_stand(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("stand_route1"):
		await Dialog.say("STAND_DONE", "arepera")
		return
	await Dialog.say("STAND_HELLO", "arepera", "happy")
	var offer := Relics.offer(STAND_POOL, 3, map.rng)
	var labels := offer.map(func(id): return tr("RELIC_" + id.to_upper()))
	var i: int = await _pick_relic(offer)
	var id: String = offer[i]
	var dropped: String = GameState.relics[0] if GameState.relics.size() >= Relics.MAX_BLESSINGS else ""
	var lines := Relics.pick(id)
	if Data.relics[id].get("on_pick", {}).has("unlock_hidden"):
		lines.append_array(await _unlock_hidden())
	Audio.play_sfx("blessing")
	GameState.set_flag("stand_route1")
	await Dialog.say("RELIC_GOT", "", "", {"name": labels[i]})
	for l in lines:
		await Dialog.say(l)
	if dropped != "" and not Data.relics[id].get("instant", false):
		await Dialog.say("RELIC_REPLACED", "", "", {"name": tr("RELIC_" + dropped.to_upper())})
	await Dialog.say("STAND_TAKE", "arepera", "happy")
	SaveManager.autosave()


## Mango verde con adobo: pick a Puchamon to wake up its hidden trait.
func _unlock_hidden() -> Array:
	var candidates := GameState.party.filter(func(m): return not m.hidden)
	if candidates.is_empty():
		return [tr("MANGO_NOTHING")]
	var labels := candidates.map(mon_label)
	var i: int = await Dialog.choose(labels, "MANGO_PICK")
	var m: Monster = candidates[i]
	m.hidden = true
	return [tr("MANGO_UNLOCKED").format({"name": m.display_name(), "trait": tr("TRAIT_" + m.trait_id().to_upper())})]


## Shows each blessing with its description, then asks which one.
func _pick_relic(offer: Array) -> int:
	for id in offer:
		await Dialog.say("%s: %s" % [tr("RELIC_" + id.to_upper()), Dialog.line("RELIC_%s_DESC" % id.to_upper())])
	return await Dialog.choose(offer.map(func(id): return "RELIC_" + id.to_upper()))


# ---------------------------------------------------------------- Bodega

## What El Portu sells: item id -> price in Bs.
const SHOP_ITEMS := {"potion": 60, "ball": 50, "remedy": 80}


func shop(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SHOP_HELLO", "portu", "happy")
	var ids := SHOP_ITEMS.keys()
	# El Portu explains each item once per visit, taking everything literally.
	var explained := {}
	while true:
		var labels := ids.map(func(id): return tr("SHOP_LINE").format({
				"item": tr("ITEM_NAME_" + id.to_upper()), "price": SHOP_ITEMS[id], "n": GameState.item_count(id)}))
		labels.append("SHOP_CREDIT")
		labels.append("SHOP_LEAVE")
		var prompt := tr("SHOP_PROMPT").format({"money": GameState.money})
		var i: int = await Dialog.choose(labels, prompt, "portu", "", labels.size() - 1)
		if i == labels.size() - 1:
			break
		if i == ids.size():
			await Dialog.say("SHOP_NO_CREDIT", "portu", "serious")
			continue
		var id: String = ids[i]
		var price: int = SHOP_ITEMS[id]
		if not explained.has(id):
			explained[id] = true
			await Dialog.say("SHOP_ABOUT_" + id.to_upper(), "portu")
		if GameState.money < price:
			await Dialog.say("SHOP_BROKE", "portu")
			continue
		GameState.money -= price
		GameState.add_item(id)
		Audio.play_sfx("coin")
	await Dialog.say("SHOP_BYE", "portu", "happy")


func sign_fiado(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_FIADO")


# ---------------------------------------------------------------- Puchamon Center

func heal_center_enter(_map: WorldMap, _npc: Actor) -> void:
	# Last place you wake up after losing everything, and an autosave so
	# Pollo's breakup game over sends you back here.
	GameState.respawn = {"map": "heal_center", "position": [5, 4]}
	SaveManager.autosave()


## Box entries shown per page when taking a Puchamon out of the PC.
const BOX_PAGE := 8


## The PC: store Puchamon in the box or take them out. Stored ones get healed.
func pc(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("PC_HELLO")
	while true:
		var i: int = await Dialog.choose(["PC_DEPOSIT", "PC_WITHDRAW", "PC_LEAVE"], "PC_PROMPT", "", "", 2)
		match i:
			0:
				await _pc_deposit()
			1:
				await _pc_withdraw()
			_:
				return


func mon_label(m: Monster) -> String:
	return "%s%s  %s %d" % [m.display_name(), " ✦" if m.rare else "", tr("LV"), m.level]


func _pc_deposit() -> void:
	var party := GameState.party
	var labels := party.map(mon_label)
	labels.append("BACK")
	var i: int = await Dialog.choose(labels, "PC_PICK_DEPOSIT", "", "", labels.size() - 1)
	if i >= party.size():
		return
	var m: Monster = party[i]
	if not party.any(func(p): return p != m and not p.fainted()):
		await Dialog.say("PC_LAST_ONE")
		return
	party.remove_at(i)
	m.heal()
	GameState.box.append(m)
	await Dialog.say("PC_DEPOSITED", "", "", {"name": m.display_name()})


func _pc_withdraw() -> void:
	var box := GameState.box
	if box.is_empty():
		await Dialog.say("PC_EMPTY")
		return
	if GameState.party.size() >= GameState.MAX_PARTY:
		await Dialog.say("PC_PARTY_FULL")
		return
	var start := 0
	while true:
		var shown := box.slice(start, start + BOX_PAGE)
		var labels := shown.map(mon_label)
		var has_more := start + BOX_PAGE < box.size()
		if has_more:
			labels.append("PC_NEXT_PAGE")
		labels.append("BACK")
		var i: int = await Dialog.choose(labels, "PC_PICK_WITHDRAW", "", "", labels.size() - 1)
		if i < shown.size():
			var m: Monster = box[start + i]
			box.remove_at(start + i)
			GameState.party.append(m)
			await Dialog.say("PC_WITHDREW", "", "", {"name": m.display_name()})
			return
		if has_more and i == shown.size():
			start += BOX_PAGE
			continue
		return


func nurse(map: WorldMap, _npc: Actor) -> void:
	var choice: int = await Dialog.choose(["NURSE_HEAL", "NURSE_FLIRT", "NURSE_LEAVE"], "NURSE_HELLO", "lubinoso", "happy")
	match choice:
		0:
			GameState.heal_party()
			Audio.play_sfx("heal")
			await Dialog.say("NURSE_HEALED", "lubinoso", "happy")
			SaveManager.autosave()
		1:
			await _flirt(map)
		_:
			await Dialog.say("NURSE_BYE", "lubinoso")


func _flirt(map: WorldMap) -> void:
	if GameState.player_id == "pollo":
		await _pollo_breakup()
		return
	var own_line := "FLIRT_LINE." + GameState.player_id
	if tr(own_line) != own_line:
		await Dialog.say(own_line, GameState.player_id, "happy")
	await Dialog.say("NURSE_FLIRT_REPLY", "lubinoso", "flirty")
	var trainer: Dictionary = Data.trainers.trainers.lubinoso.duplicate()
	trainer.name = tr("NAME_LUBINOSO")
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, "lubinoso")
	if outcome == BattleEngine.Outcome.WON:
		GameState.set_flag("beat_lubinoso")
		await Dialog.say("NURSE_WIN", "lubinoso", "happy")
		GameState.heal_party()
	elif outcome == BattleEngine.Outcome.LOST:
		pass  # blackout() already heals you here and Lubinoso comments


## Plan 2.3: Pollo flirts, his girlfriend shows up and dumps him. Game over.
func _pollo_breakup() -> void:
	await Dialog.say("POLLO_FLIRT", "pollo", "happy")
	Audio.stop_music_scratch()
	# No name label yet: she's still "???" at this point.
	await Dialog.say("POLLA_WHO")
	await Dialog.say("POLLA_1", "polla", "angry")
	await Dialog.say("POLLA_2", "polla", "breakup")
	await Dialog.say("POLLO_SAD", "pollo", "surprised")
	GameState.pollo_breakups += 1
	SceneRouter.go_to("res://scenes/ui/game_over.tscn", 0.6)


# ---------------------------------------------------------------- Gym

func gym_leader(map: WorldMap, npc: Actor) -> void:
	var leader: String = npc.get_meta("look")
	var me := GameState.player_id
	if GameState.flag("badge_proceres"):
		await Dialog.say("GYM_AFTER." + leader, leader)
		return
	var intro := "GYM_INTRO.%s.%s" % [leader, me]
	await Dialog.say(intro if tr(intro) != intro else "GYM_INTRO." + leader, leader, "serious")
	var trainer := {
		"name": tr(Data.CHARACTERS[leader].name_key),
		"team": Data.leader_team(leader, GameState.leader_tier(leader)),
		"reward": int(Data.trainers.leaders[leader].reward),
	}
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, leader)
	if outcome == BattleEngine.Outcome.WON:
		GameState.set_flag("badge_proceres")
		await Dialog.say("GYM_LOSE." + leader, leader, "surprised")
		Audio.play_sfx("level_up")
		await Dialog.say("GOT_CHAPA")
		SaveManager.autosave()
