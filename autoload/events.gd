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
	# "say:KEY" just shows that line (classroom doors, plaques...).
	if event_id.begins_with("say:"):
		await Dialog.say(event_id.substr(4))
		return
	if event_id == "" or not has_method(event_id):
		push_warning("Unknown event: " + event_id)
		return
	await call(event_id, map, npc)


# ---------------------------------------------------------------- Avenida Unda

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
	await Dialog.say("NPC_LADY", "vieja_salia")


func npc_oldman(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("NPC_OLDMAN", "oldman", "happy")


func sign_town(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_TOWN")


func sign_bust(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_BUST")


func sign_center(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_CENTER")


func sign_gym(map: WorldMap, _npc: Actor) -> void:
	var leader: String = Data.leaders_for(GameState.player_id)[int(map.data.get("gym_tier", 0))]
	# SIGN_GYM_<LEADER>, not SIGN_GYM.<leader>: a ".crispo" key would also be
	# the line for whoever plays Crispo, in every town.
	var key := "SIGN_GYM_" + leader.to_upper()
	await Dialog.say(key if tr(key) != key else "SIGN_GYM", "", "", {"leader": tr(Data.leader_name_key(leader))})


func door_locked(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("DOOR_LOCKED")


## The house by the start: a nod to a friend who plays cuatro in the orchestra.
## Jhosttyn's joropo: whichever of these exists.
const JOROPO_FILES := ["res://assets/audio/music/joropo.ogg", "res://assets/audio/music/joropo.wav"]


## Jhosttyn's house ("el Cuatrico", he plays cuatro in the national
## orchestra). Locked, unless you carry a curse: then he opens and plays the
## mal de ojo away. The coplero on Route 3 hints at it.
func door_cuatro(map: WorldMap, _npc: Actor) -> void:
	if GameState.curses.is_empty():
		await Dialog.say("DOOR_CUATRO")
		return
	await Dialog.say("JHOSTTYN_OPENS")
	await Dialog.say("JHOSTTYN_HELLO", "jhosttyn")
	# A real joropo while he plays, if we have one.
	var found := JOROPO_FILES.filter(func(f): return ResourceLoader.exists(f))
	var joropo := not found.is_empty()
	if joropo:
		Audio.play_music(found[0], 0.2)
	else:
		Audio.play_sfx("blessing")
	await Dialog.say("JHOSTTYN_PLAYS")
	GameState.curses.clear()
	await Dialog.say("JHOSTTYN_CURED", "jhosttyn", "happy")
	if joropo:
		Audio.play_music(map.data.get("music", ""))
	SaveManager.autosave()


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


## Puchabolas Bonaldes gives you when you beat him.
const BONALDES_BALLS := 3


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
		# A gift, and a word with the boatman (the chalana is free from now on).
		await Dialog.say("BONALDES_GIFT", "bonaldes", "happy")
		GameState.add_item("ball", BONALDES_BALLS)
		Audio.play_sfx("level_up")
		await Dialog.say("GOT_ITEMS", "", "", {"n": BONALDES_BALLS, "item": tr("ITEM_NAME_BALL")})


# ---------------------------------------------------------------- Route 2

const CHALANA_FARE := 20


func sign_route2(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_ROUTE2")


## What's left of the bridge Primitivo promised.
func sign_bridge(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_BRIDGE_1")
	await Dialog.say("SIGN_BRIDGE_2")


## The chalana (river ferry): pay the fare or sit through a joke.
func chalana(map: WorldMap, _npc: Actor) -> void:
	var south := map.player.cell.y >= 13
	# Friends of Bonaldes ride on credit (which he never collects).
	if GameState.flag("beat_bonaldes"):
		if await Dialog.choose(["CHALANA_CROSS", "CHALANA_NO"], "CHALANA_BONALDES", "boatman", "", 1) == 1:
			return
		await _chalana_go(map, south)
		return
	var i: int = await Dialog.choose(["CHALANA_PAY", "CHALANA_JOKE", "CHALANA_NO"], "CHALANA_HELLO", "boatman", "", 2)
	if i == 2:
		return
	if i == 0 and GameState.money >= CHALANA_FARE:
		GameState.money -= CHALANA_FARE
		Audio.play_sfx("coin")
	else:
		# No money: he tells you the joke anyway.
		if i == 0:
			await Dialog.say("CHALANA_BROKE", "boatman")
		await Dialog.say("CHALANA_JOKE_TELL", "boatman")
		await Dialog.say("CHALANA_JOKE_END", "boatman")
	await _chalana_go(map, south)


func _chalana_go(map: WorldMap, south: bool) -> void:
	if not GameState.flag("chalana_bridge"):
		GameState.set_flag("chalana_bridge")
		await Dialog.say("CHALANA_BRIDGE", "boatman")
	await Dialog.say("CHALANA_GO", "boatman")
	if not alive(map):
		return
	WorldMap.go(map.id, Vector2i(12, 9) if south else Vector2i(13, 14), "up" if south else "down")


func route2_fisher(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "route2_fisher", "fisher") 


## The river girl: she dares you, you blush (Pollo has a girlfriend), she
## calls you pajero and fights you.
func route2_girl(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("beat_route2_girl"):
		await Dialog.say("ROUTE2_GIRL_AFTER", "river_girl")
		return
	await Dialog.say("ROUTE2_GIRL_INTRO", "river_girl", "happy")
	var me := GameState.player_id
	await Dialog.say("ROUTE2_GIRL_REPLY", me, "happy" if me == "pollo" else "surprised")
	await Dialog.say("ROUTE2_GIRL_FIGHT", "river_girl", "serious")
	var trainer: Dictionary = Data.trainers.trainers.route2_girl.duplicate()
	trainer.name = tr("NAME_RIVER_GIRL")
	trainer.taunt = tr("ROUTE2_GIRL_TAUNT")
	if not alive(map):
		return
	if await map.trainer_battle(trainer, "river_girl") == BattleEngine.Outcome.WON:
		GameState.set_flag("beat_route2_girl")
		await Dialog.say("ROUTE2_GIRL_WIN", "river_girl", "happy")


## A plain route trainer: intro line, battle, after line. Keys: <ID>_INTRO,
## <ID>_WIN, <ID>_AFTER; team and name in trainers.json.
func _route_trainer(map: WorldMap, trainer_id: String, who: String) -> void:
	var key := trainer_id.to_upper()
	if GameState.flag("beat_" + trainer_id):
		await Dialog.say(key + "_AFTER", who)
		return
	await Dialog.say(key + "_INTRO", who)
	var trainer: Dictionary = Data.trainers.trainers[trainer_id].duplicate()
	trainer.name = tr("NAME_" + who.to_upper())
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, who)
	if outcome == BattleEngine.Outcome.WON:
		GameState.set_flag("beat_" + trainer_id)
		await Dialog.say(key + "_WIN", who)


# ---------------------------------------------------------------- Route 3

## Chance the Sayona shows up for someone who didn't flirt with Lubinoso.
const SAYONA_CHANCE := 0.35


func bm_north_gate(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("BM_NORTH_GATE", "neighbor")


## The neighbor by the road north: the gate warning, or once you have the
## chapa, a warning about Dracula's car.
func bm_north_neighbor(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("BM_NORTH_DRACULA" if GameState.flag("badge_bellomonte") else "BM_NORTH_GATE", "neighbor")


func sign_route3(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_ROUTE3")


func route3_north_block(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("ROUTE3_NORTH_BLOCK")


## First time on the night savanna: the Silbón whistles. Legend says that
## when he sounds far away he's close (curse), and when he sounds close he's
## far (nothing happens).
func route3_enter(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("route3_visited"):
		return
	GameState.set_flag("route3_visited")
	await Dialog.say("ROUTE3_INTRO")
	var near := map.rng.randf() < 0.5
	Audio.stop_music()
	Audio.play_sfx("silbon_near" if near else "silbon_far")
	await Dialog.say("SILBON_HEAR_NEAR" if near else "SILBON_HEAR_FAR")
	if near:
		await Dialog.say("SILBON_SAFE")
	else:
		await Dialog.say("SILBON_CURSED")
		Relics.add_curse("silbon")
		await Dialog.say("CURSE_GOT", "", "", {"name": tr("RELIC_SILBON")})
		await Dialog.say("RELIC_SILBON_DESC")
	Audio.play_music(map.data.get("music", ""))
	SaveManager.autosave()


## The Sayona, across the middle of the savanna. She always comes for anyone
## who flirted with Lubinoso; for the rest it's a roll each time you cross
## (once per visit), until she shows up. After that she leaves you alone.
func sayona(map: WorldMap, _npc: Actor) -> void:
	# After the Devil's defeat it's daytime: no Sayona.
	if GameState.flag("sayona_met") or GameState.flag("beat_diablo") or map.has_meta("sayona_rolled"):
		return
	map.set_meta("sayona_rolled", true)
	var flirted := GameState.flag("flirted_lubinoso")
	if not flirted and map.rng.randf() >= SAYONA_CHANCE:
		return
	GameState.set_flag("sayona_met")
	Audio.stop_music()
	Audio.play_sfx("sayona")
	await Dialog.say("SAYONA_APPEARS")
	await Dialog.say("SAYONA_FLIRTED" if flirted else "SAYONA_LINE", "sayona", "happy" if flirted else "serious")
	Relics.add_curse("sayona")
	await Dialog.say("CURSE_GOT", "", "", {"name": tr("RELIC_SAYONA")})
	await Dialog.say("RELIC_SAYONA_DESC")
	await Dialog.say("SAYONA_GONE")
	Audio.play_music(map.data.get("music", ""))
	SaveManager.autosave()


## Money and a blessing for beating the Devil.
const DIABLO_REWARD_BLESSING := "florentino"


func sign_mata(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_MATA")


## El Diablo, our tribute to Florentino y el Diablo: a contrapunteo, then a
## Puchamon battle. Beat him and the sun comes up: he vanishes and the
## savanna is daytime for good.
func diablo(map: WorldMap, _npc: Actor) -> void:
	var me := GameState.player_id
	await Dialog.say("DIABLO_HELLO", "diablo", "happy")
	await Dialog.say("DIABLO_REPLY", me, "serious")
	await Dialog.say("DIABLO_COPLA", "diablo")
	await Dialog.say("DIABLO_COPLA_REPLY", me, "serious")
	await Dialog.say("DIABLO_FIGHT", "diablo", "serious")
	var trainer: Dictionary = Data.trainers.trainers.diablo.duplicate()
	trainer.name = tr("NAME_DIABLO")
	trainer.taunt = tr("DIABLO_TAUNT")
	if not alive(map):
		return
	if await map.trainer_battle(trainer, "diablo") != BattleEngine.Outcome.WON:
		return
	GameState.set_flag("beat_diablo")
	await Dialog.say("DIABLO_LOSE", "diablo", "surprised")
	Audio.stop_music()
	await Dialog.say("DIABLO_DAWN")
	Relics.pick(DIABLO_REWARD_BLESSING)
	Audio.play_sfx("blessing")
	await Dialog.say("RELIC_GOT", "", "", {"name": tr("RELIC_" + DIABLO_REWARD_BLESSING.to_upper())})
	await Dialog.say("RELIC_%s_DESC" % DIABLO_REWARD_BLESSING.to_upper())
	await Dialog.say("DIABLO_PALANTE", me, "happy")
	if alive(map):
		# Reload the clearing: daylight, and no Devil.
		WorldMap.go(map.id, map.player.cell, map.player.facing)


func route3_coplero(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "route3_coplero", "coplero")


func route3_mototaxi(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "route3_mototaxi", "mototaxi")


# ---------------------------------------------------------------- Route 4

func sign_route4(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_ROUTE4")


func route4_north_block(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("ROUTE4_NORTH_BLOCK")


## A mountain spring: your team rests (there's no Centro up here).
func spring(_map: WorldMap, _npc: Actor) -> void:
	GameState.heal_party()
	Audio.play_sfx("heal")
	await Dialog.say("SPRING_HEAL")


## The Viejo pajúo again. You tell him you fought the Devil; now he's the one
## who doesn't believe it.
func route4_viejo(_map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("route4_viejo"):
		await Dialog.say("ROUTE4_VIEJO_AFTER", "oldman")
		return
	GameState.set_flag("route4_viejo")
	await Dialog.say("ROUTE4_VIEJO_HELLO", "oldman")
	await Dialog.say("ROUTE4_VIEJO_TELL", GameState.player_id, "serious")
	await Dialog.say("ROUTE4_VIEJO_DOUBT", "oldman")


## The cachapera on Route 4: a blessing stand.
func cachapa_stand(map: WorldMap, _npc: Actor) -> void:
	await _blessing_stand(map, "stand_route4", "cachapera", "CACHAPA_")


func route4_gallero(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "route4_gallero", "gallero")


func route4_pajarero(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "route4_pajarero", "pajarero")


func route4_excursionista(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "route4_excursionista", "excursionista")


## Burgen Kid in Bello Monte. The cashier knows Pollo; everyone else gets
## asked about him.
func burgen_kid(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("BURGEN_KID")


func garzon_door(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("GARZON_DOOR")


func skate_park(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SKATE_PARK")


# ---------------------------------------------------------------- El Progreso

func progreso_enter(_map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("visited_progreso"):
		return
	GameState.set_flag("visited_progreso")
	await Dialog.say("PROGRESO_INTRO")
	SaveManager.autosave()


func sign_progreso(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_PROGRESO")


func sign_cdi(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_CDI")


func sign_bodega_progreso(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_BODEGA_PROGRESO")


func progreso_north_gate(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("PROGRESO_NORTH_GATE")


func progreso_neighbor(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("PROGRESO_NEIGHBOR", "vecina")


## The line outside El Progreso's CDI. Everybody came for something; the
## last one just saw a line and got in.
func cdi_line_1(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("CDI_LINE_1", "oldman")


func cdi_line_2(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("CDI_LINE_2", "neighbor")


func cdi_line_3(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("CDI_LINE_3", "phone_guy")


func cdi_door(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("CDI_DOOR")


func cdi_line_last(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("CDI_LINE_LAST", "mototaxi")


# ---------------------------------------------------------------- Route 5 and El Túnel

func sign_route5(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_ROUTE5")


func sign_tunel(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_TUNEL")


## The fresas con crema stand on the way up to the Andes: a blessing stand.
func fresas_stand(map: WorldMap, _npc: Actor) -> void:
	await _blessing_stand(map, "stand_route5", "fresera", "FRESAS_")


func route5_gocho(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "route5_gocho", "gocho")


func route5_ciclista(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "route5_ciclista", "ciclista")


func tunnel_camionero(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "tunnel_camionero", "camionero")


# ---------------------------------------------------------------- Bello Monte

const BLACK_MARKET_PRICE := 150
const BLACK_MARKET_POOL := ["pumagas", "mango", "cachicamo", "crispo_phone", "arepa", "toche", "tizana"]
## Chance the black market sells you a curse instead.
const BLACK_MARKET_SCAM := 0.25


func bellomonte_enter(_map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("visited_bellomonte"):
		return
	GameState.set_flag("visited_bellomonte")
	await Dialog.say("BELLOMONTE_INTRO")
	SaveManager.autosave()


func sign_bellomonte(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_BELLOMONTE")


func sign_streetlight(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_STREETLIGHT")


func bm_warning(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("BM_WARNING", "neighbor")


func bm_phone(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("BM_PHONE_1", "phone_guy")
	await Dialog.say("BM_PHONE_2", "phone_guy")


## Primitivo, the governor, handing out pamphlets.
func primitivo(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("PRIMITIVO_1", "primitivo")
	await Dialog.say("PRIMITIVO_2", "primitivo")
	await Dialog.say("PRIMITIVO_BRIDGE", "primitivo")


## Manuel, Primitivo's assistant and closet otaku. Fights you once.
func manuel(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("beat_manuel"):
		await Dialog.say("MANUEL_AFTER", "manuel")
		return
	await Dialog.say("MANUEL_INTRO", "manuel")
	var trainer: Dictionary = Data.trainers.trainers.manuel.duplicate()
	trainer.name = tr("NAME_MANUEL")
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, "manuel")
	if outcome == BattleEngine.Outcome.WON:
		GameState.set_flag("beat_manuel")
		await Dialog.say("MANUEL_WIN", "manuel")
		await Dialog.say("MANUEL_WIN_PRIMITIVO", "primitivo")


## Rubén, Pollo's cousin: an optional fight for everyone but Pollo (for
## Pollo he's the leader instead).
func ruben(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "ruben", "ruben")


## Blessings for money, no guarantee: sometimes it's a curse.
func black_market(map: WorldMap, _npc: Actor) -> void:
	var i: int = await Dialog.choose(["BLACK_MARKET_BUY", "BLACK_MARKET_NO"], "BLACK_MARKET_HELLO", "vendor", "", 1)
	if i != 0:
		await Dialog.say("BLACK_MARKET_BYE", "vendor")
		return
	if GameState.money < BLACK_MARKET_PRICE:
		await Dialog.say("BLACK_MARKET_BROKE", "vendor")
		return
	GameState.money -= BLACK_MARKET_PRICE
	Audio.play_sfx("coin")
	if map.rng.randf() < BLACK_MARKET_SCAM:
		var curse: String = ["apagon", "gasolina"][map.rng.randi_range(0, 1)]
		Audio.stop_music_scratch()
		await Dialog.say("BLACK_MARKET_SCAM", "vendor")
		Relics.add_curse(curse)
		await Dialog.say("CURSE_GOT", "", "", {"name": tr("RELIC_" + curse.to_upper())})
		await Dialog.say("RELIC_%s_DESC" % curse.to_upper())
		Audio.play_music(map.data.get("music", ""))
		return
	var offer := Relics.offer(BLACK_MARKET_POOL, 2, map.rng)
	if offer.is_empty():
		await Dialog.say("BLACK_MARKET_EMPTY", "vendor")
		return
	var pick: int = await _pick_relic(offer)
	var id: String = offer[pick]
	var lines := Relics.pick(id)
	if Data.relics[id].get("on_pick", {}).has("unlock_hidden"):
		lines.append_array(await _unlock_hidden())
	Audio.play_sfx("blessing")
	await Dialog.say("RELIC_GOT", "", "", {"name": tr("RELIC_" + id.to_upper())})
	for l in lines:
		await Dialog.say(l)
	SaveManager.autosave()


## Blessing spot: pick 1 of 3 (plan 2.4). Once per save.
func arepa_stand(map: WorldMap, _npc: Actor) -> void:
	await _blessing_stand(map, "stand_route1", "arepera", "STAND_")


## Rafa, the perrocalientero on Route 3.
func rafa_stand(map: WorldMap, _npc: Actor) -> void:
	await _blessing_stand(map, "stand_route3", "rafa", "RAFA_")


## A food stand that's out of food but has blessings: pick 1 of 3, once per
## save. Lines: <prefix>HELLO, <prefix>TAKE, <prefix>DONE.
func _blessing_stand(map: WorldMap, flag: String, who: String, prefix: String) -> void:
	if GameState.flag(flag):
		await Dialog.say(prefix + "DONE", who)
		return
	await Dialog.say(prefix + "HELLO", who, "happy")
	var offer := Relics.offer(STAND_POOL, 3, map.rng)
	var labels := offer.map(func(id): return tr("RELIC_" + id.to_upper()))
	var i: int = await _pick_relic(offer)
	var id: String = offer[i]
	var dropped: String = GameState.relics[0] if GameState.relics.size() >= Relics.MAX_BLESSINGS else ""
	var lines := Relics.pick(id)
	if Data.relics[id].get("on_pick", {}).has("unlock_hidden"):
		lines.append_array(await _unlock_hidden())
	Audio.play_sfx("blessing")
	GameState.set_flag(flag)
	await Dialog.say("RELIC_GOT", "", "", {"name": labels[i]})
	for l in lines:
		await Dialog.say(l)
	if dropped != "" and not Data.relics[id].get("instant", false):
		await Dialog.say("RELIC_REPLACED", "", "", {"name": tr("RELIC_" + dropped.to_upper())})
	await Dialog.say(prefix + "TAKE", who, "happy")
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


# ---------------------------------------------------------------- Fe y Alegría

## First time in: some of the staff came out of the art generator a bit plain.
func fya_enter(_map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("visited_fya"):
		return
	GameState.set_flag("visited_fya")
	await Dialog.say("FYA_GENERIC", GameState.player_id)


## Padre Vélaz's bust: the plaque, and the feeling it used to be on the other side.
func fya_bust(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("FYA_BUST")
	await Dialog.say("FYA_BUST_SIDE", GameState.player_id)


## What Ana sells at the cantina window: [id, price in Bs]. It's eaten on the
## spot: the combo heals half, the pizza heals fully (and cures), the
## pastelitos get the fainted back on their feet.
const CANTINA := [["combo", 25], ["pizza", 50], ["pastelitos", 50]]


func cantina(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("ANA_HELLO", "ana")
	while true:
		var labels: Array = CANTINA.map(func(c): return tr("ANA_ITEM").format(
				{"item": tr("ANA_" + c[0].to_upper()), "price": c[1]}))
		labels.append("ANA_LEAVE")
		var prompt := tr("SHOP_PROMPT").format({"money": GameState.money})
		var i: int = await Dialog.choose(labels, prompt, "ana", "", labels.size() - 1)
		if i == labels.size() - 1:
			break
		var food: String = CANTINA[i][0]
		var price: int = CANTINA[i][1]
		if GameState.money < price:
			await Dialog.say("ANA_BROKE", "ana")
			continue
		GameState.money -= price
		Audio.play_sfx("coin")
		for m in GameState.party:
			match food:
				"combo":
					if m.hp > 0:
						m.hp = mini(m.max_hp(), m.hp + m.max_hp() / 2)
				"pizza":
					if m.hp > 0:
						m.hp = m.max_hp()
						m.status = ""
				"pastelitos":
					if m.hp <= 0:
						m.hp = maxi(1, m.max_hp() / 2)
		await Dialog.say("ANA_EAT_" + food.to_upper())
	await Dialog.say("ANA_BYE", "ana")
	SaveManager.autosave()


## The subdirectora outside Coordinación remembers each of them.
func marjan(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("MARJAN", "marjan")


## El Guache: a great teacher, remembered for the names he shouts. A new one
## each time you talk to him.
var _guache_turn := 0


func guache(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("GUACHE_%d" % (_guache_turn % 5 + 1), "guache")
	_guache_turn += 1


func tio_manuel(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("TIO_MANUEL", "tio_manuel")


func valecillo(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("VALECILLO", "valecillo")


## Oscar asks around; El G8 gets some hygiene advice first.
var _oscar_turn := 0


func oscar(_map: WorldMap, _npc: Actor) -> void:
	var keys := ["OSCAR_ZORRO", "OSCAR_SIMON"]
	if GameState.player_id == "g8":
		keys.push_front("OSCAR_G8")
	await Dialog.say(keys[_oscar_turn % keys.size()], "oscar")
	_oscar_turn += 1


func cristancho(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("CRISTANCHO", "cristancho")


func carmelo(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("CARMELO", "carmelo")


func carmen(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("CARMEN", "carmen")


## The cancha tournament, run by Jesús el malo (bad grades, good guy): the
## whole gang but you, one round each time you talk to him, so you can eat at
## Ana's in between. Then the final against Yisu el bueno? (who stole El G8's
## Canaima), and the Canaima as the prize. Needs El Progreso's chapa.
const TOURNAMENT := ["crispo", "pollo", "g8", "liandro", "ruben", "manuel"]


func _tournament_left() -> Array:
	return TOURNAMENT.filter(func(id): return id != GameState.player_id and not GameState.flag("fya_beat_" + id))


func jesus_malo(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("fya_champion"):
		await Dialog.say("JESUS_MALO_DONE", "jesus_malo")
		return
	if not GameState.flag("badge_progreso"):
		await Dialog.say("JESUS_MALO_NO_BADGE", "jesus_malo")
		return
	var left := _tournament_left()
	if left.is_empty():
		await Dialog.say("JESUS_MALO_FINAL", "jesus_malo")
		return
	if not GameState.flag("fya_signed_up"):
		await Dialog.say("JESUS_MALO_HELLO", "jesus_malo")
		var i: int = await Dialog.choose(["JESUS_MALO_YES", "JESUS_MALO_NO"], "", "jesus_malo", "", 1)
		if i != 0:
			return
		GameState.set_flag("fya_signed_up")
	var rival: String = left[0]
	var rival_name := tr(Data.leader_name_key(rival))
	await Dialog.say("JESUS_MALO_NEXT", "jesus_malo", "", {"name": rival_name, "left": left.size()})
	await Dialog.say("FYA_T_INTRO." + rival, rival)
	var trainer: Dictionary = Data.trainers.trainers["fya_" + rival].duplicate()
	trainer.name = rival_name
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, rival)
	if outcome == BattleEngine.Outcome.WON:
		GameState.set_flag("fya_beat_" + rival)
		await Dialog.say("FYA_T_LOSE." + rival, rival)
		SaveManager.autosave()


func yisu(map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("fya_champion"):
		await Dialog.say("YISU_AFTER", "yisu")
		return
	if not GameState.flag("badge_progreso") or not _tournament_left().is_empty():
		await Dialog.say("YISU_WAIT", "yisu")
		return
	await Dialog.say("YISU_INTRO", "yisu")
	var trainer: Dictionary = Data.trainers.trainers["fya_yisu"].duplicate()
	trainer.name = tr("NAME_YISU")
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, "yisu")
	if outcome != BattleEngine.Outcome.WON:
		return
	GameState.set_flag("fya_champion")
	await Dialog.say("YISU_WIN", "yisu")
	var dropped: String = GameState.relics[0] if GameState.relics.size() >= Relics.MAX_BLESSINGS else ""
	var lines := Relics.pick("canaima")
	Audio.play_sfx("blessing")
	await Dialog.say("RELIC_GOT", "", "", {"name": tr("RELIC_CANAIMA")})
	for l in lines:
		await Dialog.say(l)
	if dropped != "":
		await Dialog.say("RELIC_REPLACED", "", "", {"name": tr("RELIC_" + dropped.to_upper())})
	await Dialog.say("JESUS_MALO_CHAMPION", "jesus_malo")
	SaveManager.autosave()


# ---------------------------------------------------------------- G8 Land

func lomas_enter(_map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("visited_lomas"):
		return
	GameState.set_flag("visited_lomas")
	await Dialog.say("LOMAS_INTRO", GameState.player_id)
	SaveManager.autosave()


func lomas_excursionista(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "lomas_excursionista", "excursionista")


func lomas_parapente(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "lomas_parapente", "parapentista")


func sc_enter(_map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("visited_sancristobal"):
		return
	GameState.set_flag("visited_sancristobal")
	await Dialog.say("SC_INTRO")
	await Dialog.say("SC_INTRO_2", GameState.player_id)
	SaveManager.autosave()


## The colector, the kind of bus El G8 used to work on: back down to any
## town you've been to. El G8 rides free (once a colector, always a colector).
const BUS_FARE := 30
const BUS_STOPS := [["los_proceres", "TOWN_PROCERES", "intro_done"],
		["bello_monte", "TOWN_BELLOMONTE", "visited_bellomonte"],
		["el_progreso", "TOWN_PROGRESO", "visited_progreso"]]


func colector(map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("COLECTOR_HELLO", "chofer")
	var stops := BUS_STOPS.filter(func(s): return GameState.flag(s[2]))
	var labels := stops.map(func(s): return tr(s[1]))
	labels.append("COLECTOR_STAY")
	var i: int = await Dialog.choose(labels, "COLECTOR_PROMPT", "chofer", "", labels.size() - 1)
	if i == labels.size() - 1:
		await Dialog.say("COLECTOR_BYE", "chofer")
		return
	var free := GameState.player_id == "g8"
	if not free and GameState.money < BUS_FARE:
		await Dialog.say("COLECTOR_BROKE", "chofer")
		return
	if not free:
		GameState.money -= BUS_FARE
		Audio.play_sfx("coin")
	await Dialog.say("COLECTOR_GO", "chofer")
	if not alive(map):
		return
	WorldMap.go(stops[i][0], bus_stop_cell(stops[i][0]), "down")


## Where the colector leaves you in a town: outside its Puchamon center.
static func bus_stop_cell(map_id: String) -> Vector2i:
	for w in Data._load_json("res://data/maps/%s.json" % map_id).get("warps", []):
		if str(w.to).begins_with("heal_center"):
			return Vector2i(w.at[0], w.at[1] + 1)
	return Vector2i(1, 1)


## Pastelitos andinos and arepas de trigo: a blessing stand.
func pastelitos_stand(map: WorldMap, _npc: Actor) -> void:
	await _blessing_stand(map, "stand_sancristobal", "pastelera", "PASTELITOS_")


func profesor(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("PROFESOR_1", "profesor")
	await Dialog.say("PROFESOR_2", "profesor")


func sc_hincha(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "sc_hincha", "hincha")


func sc_hincha_2(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("HINCHA_2", "hincha")


func pimpinero(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("PIMPINERO", "pimpinero")


func sc_gocho(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SC_GOCHO", "gocho")


func chorro_enter(_map: WorldMap, _npc: Actor) -> void:
	if GameState.flag("visited_chorro"):
		return
	GameState.set_flag("visited_chorro")
	await Dialog.say("CHORRO_INTRO")
	SaveManager.autosave()


func chorro_turista(map: WorldMap, _npc: Actor) -> void:
	await _route_trainer(map, "chorro_turista", "turista")


# ---------------------------------------------------------------- Bodega

## What El Portu sells: item id -> price in Bs.
const SHOP_ITEMS := {"potion": 60, "ball": 50, "remedy": 80}


## El Portu's shops. A map's "shop_style" picks his hello and goodbye: the
## licorería in Bello Monte (LICOR_), his third branch in El Progreso (PORTU3_),
## and Farmatodo in San Cristóbal, where he somehow works too (FARMATODO_).
const SHOP_GREETINGS := {"licor": "LICOR_", "progreso": "PORTU3_", "farmatodo": "FARMATODO_"}

## Same items everywhere.
func shop(map: WorldMap, _npc: Actor) -> void:
	var greet: String = SHOP_GREETINGS.get(map.data.get("shop_style", ""), "SHOP_")
	await Dialog.say(greet + "HELLO", "portu", "happy")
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
	await Dialog.say(greet + "BYE", "portu", "happy")


func sign_fiado(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_FIADO")


func sign_licor(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_LICOR_INSIDE")


func sign_licoreria(_map: WorldMap, _npc: Actor) -> void:
	await Dialog.say("SIGN_LICORERIA")


## The licorería's dog. She cries; nobody knows why.
func perra(_map: WorldMap, _npc: Actor) -> void:
	Audio.play_sfx("dog")
	await Dialog.say("PERRA_1")
	await Dialog.say("PERRA_2", "portu")


# ---------------------------------------------------------------- Puchamon Center

func heal_center_enter(map: WorldMap, _npc: Actor) -> void:
	# Last place you wake up after losing everything, and an autosave so
	# Pollo's breakup game over sends you back here.
	GameState.respawn = {"map": map.id, "position": [5, 4]}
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
	# The Sayona remembers this (Route 3).
	GameState.set_flag("flirted_lubinoso")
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

## The town leader in their house. The map's "gym" block says which chapa
## (flag) and town name it gives.
func gym_leader(map: WorldMap, npc: Actor) -> void:
	var leader: String = npc.get_meta("look")
	var me := GameState.player_id
	var gym: Dictionary = map.data.get("gym", {"badge": "badge_proceres", "town": "TOWN_PROCERES"})
	if GameState.flag(gym.badge):
		await Dialog.say("GYM_AFTER." + leader, leader)
		return
	var intro := "GYM_INTRO.%s.%s" % [leader, me]
	await Dialog.say(intro if tr(intro) != intro else "GYM_INTRO." + leader, leader, "serious")
	var trainer := {
		"name": tr(Data.leader_name_key(leader)),
		"team": Data.leader_team(leader, GameState.leader_tier(leader)),
		"reward": int(Data.trainers.leaders[leader].reward),
	}
	if not alive(map):
		return
	var outcome: int = await map.trainer_battle(trainer, leader)
	if outcome == BattleEngine.Outcome.WON:
		GameState.set_flag(gym.badge)
		await Dialog.say("GYM_LOSE." + leader, leader, "surprised")
		Audio.play_sfx("level_up")
		await Dialog.say("GOT_CHAPA", "", "", {"town": tr(gym.town)})
		SaveManager.autosave()
