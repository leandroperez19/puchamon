class_name BattleEngine
extends RefCounted
## Turn-based battle rules, no nodes: ported from the Flutter demo's battle.dart.
## Every action returns a list of events (dictionaries) that the battle scene
## plays back one by one:
##   {text, player, foe, anim, hide_player, hide_foe, show_trainer}
## where player/foe are snapshots taken at that moment, so HP bars move in step
## with the messages.

enum Outcome { ONGOING, WON, LOST, RAN, CAUGHT }

const POTION_HEAL := 30
const BASE_CRIT := 1.0 / 16.0
## Status effects: one at a time, kept after battle until healed.
##   sleep: skips 1-3 turns.  burn: -1/16 HP per turn, hits 25% softer.
##   paralysis: half speed, 25% chance to lose the turn.  poison: -1/8 HP per turn.
const STATUSES := ["sleep", "burn", "paralysis", "poison"]
## Types that can't get a status.
const STATUS_IMMUNE := {"burn": "fire", "paralysis": "volt"}

var rng: RandomNumberGenerator
## null for wild battles; otherwise {name, team, reward, ...} from trainers.json.
var trainer = null
var foe_team: Array[Monster] = []
var player_index := 0
var foe_index := 0
var outcome := Outcome.ONGOING
## True when the active Puchamon fainted and the player must pick another.
var needs_switch := false

var _atk_stage := {"player": 0, "foe": 0}
var _def_stage := {"player": 0, "foe": 0}
var _endured := false
## Actions taken so far (turn 1 = the first one), for "turn 1" curses.
var _turn := 0
var _tizana_used := false
## Bug en producción: your team's attack and defense are swapped this battle.
var _swapped := false


static func wild(species_id: String, level: int, rng_: RandomNumberGenerator = null) -> BattleEngine:
	var b := BattleEngine.new()
	b._setup(null, [Monster.create(species_id, level)], rng_)
	b.foe().hidden = b.rng.randf() < Monster.HIDDEN_CHANCE
	b.foe().rare = b.rng.randf() < Monster.RARE_CHANCE
	return b


static func against(trainer_data: Dictionary, rng_: RandomNumberGenerator = null) -> BattleEngine:
	var team: Array[Monster] = []
	for entry in trainer_data.team:
		team.append(Monster.create(entry[0], int(entry[1])))
	var b := BattleEngine.new()
	b._setup(trainer_data, team, rng_)
	return b


func _setup(trainer_data, team: Array[Monster], rng_: RandomNumberGenerator) -> void:
	trainer = trainer_data
	foe_team = team
	rng = rng_ if rng_ else RandomNumberGenerator.new()
	player_index = maxi(GameState.party.find_custom(func(m): return not m.fainted()), 0)
	GameState.mark_seen(foe().species_id)


func player() -> Monster:
	return GameState.party[player_index]


func foe() -> Monster:
	return foe_team[foe_index]


func is_wild() -> bool:
	return trainer == null


func _mon(side: String) -> Monster:
	return player() if side == "player" else foe()


func _other(side: String) -> String:
	return "foe" if side == "player" else "player"


func _label(side: String) -> String:
	if side == "player":
		return player().display_name()
	return tr("FOE_PREFIX").format({"name": foe().display_name()})


static func snapshot(m: Monster) -> Dictionary:
	return {"species": m.species_id, "name": m.display_name(), "level": m.level,
			"hp": m.hp, "max_hp": m.max_hp(), "xp": m.xp_fraction(), "status": m.status, "rare": m.rare}


func _ev(text := "", anim := "", extra := {}) -> Dictionary:
	var e := {"text": text, "anim": anim}
	e.merge(extra)
	return e


func _sync(text := "", anim := "") -> Dictionary:
	return _ev(text, anim, {"player": snapshot(player()), "foe": snapshot(foe())})


func start() -> Array:
	var ev := []
	if is_wild():
		ev.append(_ev(tr("BATTLE_WILD").format({"name": foe().display_name()}), "foe_enter", {"foe": snapshot(foe())}))
		if foe().rare:
			ev.append(_ev(tr("RARE_APPEARED").format({"name": foe().display_name()}), "rare_sparkle", {"sfx": "blessing"}))
	else:
		ev.append(_ev(tr("BATTLE_TRAINER").format({"trainer": trainer.name}), "", {"show_trainer": true}))
		ev.append(_ev(tr("TRAINER_SENDS_OUT").format({"trainer": trainer.name, "name": foe().display_name()}),
				"foe_enter", {"foe": snapshot(foe())}))
	ev.append(_ev(tr("GO_MON").format({"name": player().display_name()}), "player_enter", {"player": snapshot(player())}))
	_on_enter("foe", ev)
	_on_enter("player", ev)
	if rng.randf() < Relics.stat_swap_chance():
		_swapped = true
		ev.append(_ev(Dialog.line("BUG_SWAP")))
	for c in GameState.curses:
		ev.append(_ev(tr("CURSE_ACTIVE_" + c.id.to_upper())))
	return ev


func use_move(index: int) -> Array:
	_turn += 1
	var ev := []
	var player_move: String = player().moves[index]
	if rng.randf() < Relics.tipsy_chance():
		player_move = player().moves[rng.randi_range(0, player().moves.size() - 1)]
		ev.append(_ev(tr("TIPSY").format({"name": player().display_name()})))
	var foe_move := _foe_choice()
	var p_spd := player().speed() * Relics.speed_multiplier() * Relics.team_stat_multiplier() * _status_speed(player())
	var f_spd := foe().speed() * _status_speed(foe())
	var player_first := p_spd > f_spd or (p_spd == f_spd and rng.randf() < 0.5)
	if _turn == 1:
		var p_quick := player().trait_effect() == "first_turn"
		var f_quick := foe().trait_effect() == "first_turn"
		if p_quick != f_quick:
			player_first = p_quick
			ev.append(_trait_ev("player" if p_quick else "foe"))
	if _turn == 1 and Relics.moves_last_turn1():
		player_first = false
		ev.append(_ev(tr("GASOLINA_WAIT")))
	var order := ["player", "foe"] if player_first else ["foe", "player"]
	for side in order:
		_do_move(side, player_move if side == "player" else foe_move, ev)
		if _check_faints(ev):
			return ev
	_end_of_turn(ev)
	return ev


func use_potion() -> Array:
	_turn += 1
	if GameState.item_count("potion") == 0:
		return [_ev(tr("NO_ITEMS"))]
	if player().hp == player().max_hp():
		return [_ev(tr("ALREADY_FULL_HP"))]
	GameState.add_item("potion", -1)
	var healed := mini(POTION_HEAL, player().max_hp() - player().hp)
	player().hp += healed
	var ev := [_sync(tr("USED_POTION").format({"name": player().display_name(), "hp": healed}))]
	ev[0].sfx = "heal"
	_foe_turn(ev)
	return ev


func use_remedy() -> Array:
	_turn += 1
	if GameState.item_count("remedy") == 0:
		return [_ev(tr("NO_ITEMS"))]
	if player().status == "":
		return [_ev(tr("NO_STATUS").format({"name": player().display_name()}))]
	GameState.add_item("remedy", -1)
	player().status = ""
	var ev := [_sync(tr("USED_REMEDY").format({"name": player().display_name()}))]
	ev[0].sfx = "heal"
	_foe_turn(ev)
	return ev


func throw_ball() -> Array:
	_turn += 1
	if not is_wild():
		return [_ev(tr("CANT_CATCH_TRAINER"))]
	if GameState.item_count("ball") == 0:
		return [_ev(tr("NO_ITEMS"))]
	var rate := float(foe().data().get("catch_rate", 0.3))
	if rate <= 0.0:
		return [_ev(tr("CANT_CATCH"))]
	GameState.add_item("ball", -1)
	var ev := [_ev(tr("THROW_BALL"), "ball"), _ev(tr("BALL_SHAKE"), "ball")]
	var chance := clampf(rate * (1.6 - float(foe().hp) / foe().max_hp()), 0.05, 0.95)
	if rng.randf() < chance:
		if GameState.party.size() < GameState.MAX_PARTY:
			GameState.party.append(foe())
		else:
			GameState.box.append(foe())
		GameState.mark_caught(foe().species_id)
		outcome = Outcome.CAUGHT
		ev.append(_ev(tr("CAUGHT").format({"name": foe().display_name()}), "", {"hide_foe": true, "sfx": "caught"}))
		if foe() in GameState.box:
			ev.append(_ev(tr("SENT_TO_PC").format({"name": foe().display_name()})))
	else:
		ev.append(_sync(tr("BROKE_FREE").format({"name": foe().display_name()}), "foe_enter"))
		_foe_turn(ev)
	return ev


func run() -> Array:
	if not is_wild():
		return [_ev(tr("CANT_RUN_TRAINER"))]
	if not Relics.can_flee():
		return [_ev(tr("SAYONA_NO_FLEE"))]
	outcome = Outcome.RAN
	return [_ev(tr("GOT_AWAY"), "", {"hide_player": true})]


func switch_to(index: int) -> Array:
	var next: Monster = GameState.party[index]
	if index == player_index and not needs_switch:
		return [_ev(tr("ALREADY_OUT").format({"name": next.display_name()}))]
	if next.fainted():
		return [_ev(tr("IS_FAINTED").format({"name": next.display_name()}))]
	var ev := []
	var forced := needs_switch
	if not forced:
		_turn += 1
	if not forced:
		ev.append(_ev(tr("COME_BACK").format({"name": player().display_name()}), "", {"hide_player": true}))
	player_index = index
	needs_switch = false
	_atk_stage.player = 0
	_def_stage.player = 0
	ev.append(_sync(tr("GO_MON").format({"name": player().display_name()}), "player_enter"))
	_on_enter("player", ev)
	if not forced:
		_foe_turn(ev)
	return ev


func _foe_turn(ev: Array) -> void:
	_do_move("foe", _foe_choice(), ev)
	if not _check_faints(ev):
		_end_of_turn(ev)


## Burn and poison hurt at the end of each turn.
func _end_of_turn(ev: Array) -> void:
	if player().status != "" and not player().fainted() and not _tizana_used and Relics.cures_status_once():
		_tizana_used = true
		player().status = ""
		ev.append(_sync(tr("TIZANA_CURE").format({"name": player().display_name()})))
	for side in ["player", "foe"]:
		var r := _mon(side)
		if r.trait_effect() == "regen" and not r.fainted() and r.hp < r.max_hp():
			r.hp = mini(r.max_hp(), r.hp + maxi(1, r.max_hp() / 16))
			ev.append(_sync(tr("TRAIT_REGEN").format({"name": _label(side), "trait": _trait_name(r)})))
	for side in ["player", "foe"]:
		var m := _mon(side)
		if m.fainted() or not m.status in ["burn", "poison"]:
			continue
		var hurt := maxi(1, m.max_hp() / (16 if m.status == "burn" else 8))
		m.hp = maxi(0, m.hp - hurt)
		ev.append(_sync(tr("STATUS_HURT_" + m.status.to_upper()).format({"name": _label(side)}),
				"player_hit" if side == "player" else "foe_hit"))
		if _check_faints(ev):
			return


static func _status_speed(m: Monster) -> float:
	return 0.5 if m.status == "paralysis" else 1.0


## Asleep or paralyzed: may lose the turn. Returns true if it can't move.
func _blocked_by_status(side: String, ev: Array) -> bool:
	var m := _mon(side)
	match m.status:
		"sleep":
			if m.sleep_turns <= 0:
				m.status = ""
				ev.append(_sync(tr("STATUS_WOKE_UP").format({"name": _label(side)})))
				return false
			m.sleep_turns -= 1
			ev.append(_ev(tr("STATUS_ASLEEP").format({"name": _label(side)})))
			return true
		"paralysis":
			if rng.randf() < 0.25:
				ev.append(_ev(tr("STATUS_CANT_MOVE").format({"name": _label(side)})))
				return true
	return false


## Tries to give `side` a status. With announce_fail, says so when it can't
## (for moves whose only job is the status).
func _inflict(side: String, status: String, ev: Array, announce_fail: bool) -> void:
	var m := _mon(side)
	var immune_type: String = STATUS_IMMUNE.get(status, "")
	var trait_immune: bool = status in Data.trait_data(m.trait_id()).get("statuses", [])
	if m.fainted() or m.status != "" or trait_immune or (immune_type != "" and immune_type in m.types()):
		if announce_fail:
			ev.append(_ev(tr("STATUS_NO_EFFECT").format({"name": _label(side)})))
		return
	m.status = status
	if status == "sleep":
		m.sleep_turns = rng.randi_range(1, 3)
	ev.append(_sync(tr("STATUS_GOT_" + status.to_upper()).format({"name": _label(side)})))


func _foe_choice() -> String:
	var moves: Array = foe().moves
	if rng.randf() < 0.25:
		return moves[rng.randi_range(0, moves.size() - 1)]
	var best: String = moves[0]
	var best_score := -1.0
	for id in moves:
		var s := _score(id)
		if s > best_score:
			best_score = s
			best = id
	return best


func _score(id: String) -> float:
	var m := Data.move(id)
	match m.get("effect", ""):
		"heal":
			return 60.0 if foe().hp < foe().max_hp() / 2 else 0.0
		"inflict":
			return 35.0 if player().status == "" else 0.0
		"raise_atk", "raise_def", "lower_foe_atk", "lower_foe_def":
			return 25.0 if _atk_stage.foe < 2 else 0.0
	var stab := 1.5 if m.type in foe().types() else 1.0
	return m.power * stab * Data.effectiveness(m.type, player().types())


static func _stage_mul(stage: int) -> float:
	return (2.0 + stage) / 2.0 if stage >= 0 else 2.0 / (2.0 - stage)


func _do_move(side: String, move_id: String, ev: Array) -> void:
	var move := Data.move(move_id)
	var attacker := _mon(side)
	var target := _other(side)
	var defender := _mon(target)
	if _blocked_by_status(side, ev):
		return
	ev.append(_ev(tr("USED_MOVE").format({"name": _label(side), "move": tr("MOVE_" + move_id.to_upper())}),
			"player_attack" if side == "player" else "foe_attack"))
	if _turn == 1 and move.type == "volt" and Relics.volt_fails_turn1():
		ev.append(_ev(tr("APAGON_FAIL")))
		return
	if rng.randi_range(0, 99) >= int(move.accuracy):
		ev.append(_ev(tr("MISSED")))
		return

	match move.get("effect", ""):
		"raise_atk":
			ev.append(_ev(_change_stage(_atk_stage, side, 1, tr("STAT_ATTACK"))))
			return
		"raise_def":
			ev.append(_ev(_change_stage(_def_stage, side, 1, tr("STAT_DEFENSE"))))
			return
		"lower_foe_atk":
			ev.append(_ev(_change_stage(_atk_stage, target, -1, tr("STAT_ATTACK"))))
			return
		"lower_foe_def":
			ev.append(_ev(_change_stage(_def_stage, target, -1, tr("STAT_DEFENSE"))))
			return
		"heal":
			var healed := mini(attacker.max_hp() / 2, attacker.max_hp() - attacker.hp)
			attacker.hp += healed
			var heal_ev := _sync(tr("HEALED").format({"name": _label(side), "hp": healed}))
			heal_ev.sfx = "heal"
			ev.append(heal_ev)
			return
		"inflict":
			_inflict(target, move.status, ev, true)
			return

	var eff := Data.effectiveness(move.type, defender.types())
	var crit_chance := Relics.crit_chance(BASE_CRIT) if side == "player" else BASE_CRIT
	if attacker.trait_effect() == "lucky":
		crit_chance += 0.1
	var crit := rng.randf() < crit_chance
	var crit_mul := Relics.crit_multiplier(1.5) if side == "player" else 1.5
	if defender.trait_effect() == "crit_guard":
		crit_mul = maxf(1.0, crit_mul * 0.75)
	var stab := 1.5 if move.type in attacker.types() else 1.0
	var atk := _stat(attacker, side, "atk") * _stage_mul(_atk_stage[side])
	var dfn := _stat(defender, target, "def") * _stage_mul(_def_stage[target])
	var base := float(move.power) * (atk / dfn) * (attacker.level + 8) / 120.0 + 2
	var roll := 0.85 + rng.randf() * 0.15
	var relic_mul := Relics.damage_multiplier(move.type) if side == "player" else 1.0
	var burn_mul := 0.75 if attacker.status == "burn" else 1.0
	var taken_mul := Relics.damage_taken_multiplier() if target == "player" else 1.0
	var trait_mul := 1.0
	if attacker.trait_effect() == "low_hp_boost" and move.type in attacker.types() and attacker.hp * 3 <= attacker.max_hp():
		trait_mul = 1.5
	var damage := maxi(1, roundi(base * stab * eff * (crit_mul if crit else 1.0) * roll * relic_mul * burn_mul * taken_mul * trait_mul))
	var sturdy := defender.trait_effect() == "sturdy" and defender.hp == defender.max_hp() and damage >= defender.hp and defender.hp > 1
	if sturdy:
		damage = defender.hp - 1
	defender.hp = maxi(0, defender.hp - damage)
	var endured := false
	if target == "player" and defender.hp == 0 and not _endured and Relics.endures_once():
		defender.hp = 1
		_endured = true
		endured = true

	ev.append(_sync("", "player_hit" if target == "player" else "foe_hit"))
	if crit:
		ev.append(_ev(tr("CRITICAL_HIT")))
	if eff > 1:
		ev.append(_ev(tr("SUPER_EFFECTIVE"), "", {"sfx": "super_effective"}))
	elif eff < 1:
		ev.append(_ev(tr("NOT_VERY_EFFECTIVE")))
	if endured:
		ev.append(_ev(tr("TOCHE_ENDURE").format({"name": defender.display_name()})))
	if sturdy:
		ev.append(_ev(tr("TRAIT_STURDY").format({"name": _label(target), "trait": _trait_name(defender)})))
	if trait_mul > 1.0:
		ev.append(_trait_ev(side))
	if move.has("status") and rng.randi_range(0, 99) < int(move.get("status_chance", 0)):
		_inflict(target, move.status, ev, false)


## Traits that act when a Puchamon comes out (Ladridera lowers the foe's attack).
func _on_enter(side: String, ev: Array) -> void:
	if _mon(side).trait_effect() == "intimidate":
		ev.append(_trait_ev(side))
		ev.append(_ev(_change_stage(_atk_stage, _other(side), -1, tr("STAT_ATTACK"))))


func _trait_name(m: Monster) -> String:
	return tr("TRAIT_" + m.trait_id().to_upper())


## "{name}'s {trait}!" message.
func _trait_ev(side: String) -> Dictionary:
	return _ev(tr("TRAIT_TRIGGER").format({"name": _label(side), "trait": _trait_name(_mon(side))}))


## Attack or defense for damage, with your team's blessings and curses.
func _stat(m: Monster, side: String, which: String) -> float:
	if side == "foe":
		return m.attack() if which == "atk" else m.defense()
	if _swapped:
		which = "def" if which == "atk" else "atk"
	return (m.attack() if which == "atk" else m.defense()) * Relics.team_stat_multiplier()


func _change_stage(stages: Dictionary, side: String, delta: int, stat: String) -> String:
	if delta < 0 and _mon(side).trait_effect() == "stat_drop_immune":
		return tr("TRAIT_NO_DROP").format({"name": _label(side), "trait": _trait_name(_mon(side))})
	var current: int = stages[side]
	var next := clampi(current + delta, -4, 4)
	if next == current:
		return tr("STAT_NO_CHANGE")
	stages[side] = next
	return tr("STAT_UP" if delta > 0 else "STAT_DOWN").format({"name": _label(side), "stat": stat})


## Handles fainting after an attack. Returns true if the turn should end.
func _check_faints(ev: Array) -> bool:
	if foe().fainted():
		ev.append(_ev(tr("FAINTED").format({"name": _label("foe")}), "foe_faint"))
		_award_xp(ev)
		if foe_index < foe_team.size() - 1:
			foe_index += 1
			_atk_stage.foe = 0
			_def_stage.foe = 0
			GameState.mark_seen(foe().species_id)
			ev.append(_sync(tr("TRAINER_SENDS_OUT").format({"trainer": trainer.name, "name": foe().display_name()}), "foe_enter"))
			_on_enter("foe", ev)
		else:
			outcome = Outcome.WON
			_on_win(ev)
		return true
	if player().fainted():
		ev.append(_ev(tr("FAINTED").format({"name": player().display_name()}), "player_faint"))
		if GameState.has_usable_monster():
			needs_switch = true
		else:
			outcome = Outcome.LOST
			# A trainer can rub it in ("taunt" in the trainer dictionary).
			if trainer and trainer.has("taunt"):
				ev.append(_ev("%s: «%s»" % [trainer.name, trainer.taunt]))
			ev.append(_ev(tr("BLACKED_OUT"), "", {"hide_player": true}))
		return true
	return false


func _on_win(ev: Array) -> void:
	var heal := Relics.heal_after_win()
	if heal > 0.0:
		for m in GameState.party:
			if not m.fainted():
				m.hp = mini(m.max_hp(), m.hp + ceili(m.max_hp() * heal))
		ev.append(_sync(tr("AREPA_HEAL")))
	if not is_wild():
		var reward := int(trainer.get("reward", 100))
		GameState.money += reward
		ev.append(_ev(tr("PLAYER_WINS").format({"trainer": trainer.name}), "", {"hide_foe": true, "show_trainer": true}))
		ev.append(_ev(tr("GOT_MONEY").format({"money": reward}), "", {"hide_foe": true, "show_trainer": true, "sfx": "coin"}))


func _award_xp(ev: Array) -> void:
	var mon := player()
	var gained := int(floor(float(foe().data().get("exp", 50)) * foe().level / 5.0 * (1.0 if is_wild() else 1.5)))
	mon.xp += gained
	ev.append(_ev(tr("GAINED_XP").format({"name": mon.display_name(), "xp": gained}), "", {"player": snapshot(mon)}))
	while mon.xp >= Monster.xp_for_level(mon.level + 1):
		mon.level_up()
		ev.append(_ev(tr("LEVEL_UP").format({"name": mon.display_name(), "level": mon.level}), "",
				{"player": snapshot(mon), "sfx": "level_up"}))
		for move_id in mon.moves_learned_at(mon.level):
			if move_id in mon.moves:
				continue
			var move_name := tr("MOVE_" + move_id.to_upper())
			if mon.moves.size() < 4:
				mon.moves.append(move_id)
				ev.append(_ev(tr("LEARNED_MOVE").format({"name": mon.display_name(), "move": move_name})))
			else:
				var weakest: String = mon.moves[0]
				for m in mon.moves:
					if int(Data.move(m).power) < int(Data.move(weakest).power):
						weakest = m
				mon.moves[mon.moves.find(weakest)] = move_id
				ev.append(_ev(tr("FORGOT_MOVE").format({"name": mon.display_name(),
						"old": tr("MOVE_" + weakest.to_upper()), "move": move_name})))
		var evo := mon.evolution()
		if not evo.is_empty() and mon.level >= int(evo.level):
			var old_name := mon.display_name()
			ev.append(_ev(tr("EVOLVING").format({"name": old_name})))
			mon.evolve_into(evo.into)
			GameState.mark_caught(evo.into)
			ev.append(_ev(tr("EVOLVED").format({"name": old_name, "species": mon.display_name()}), "evolve",
					{"player": snapshot(mon)}))
