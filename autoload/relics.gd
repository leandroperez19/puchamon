extends Node
## Blessings and curses (plan section 2.4). Blessings you carry live in
## GameState.relics (ids); curses in GameState.curses as {id, battles, wins},
## counting down one per battle (battle_finished). Effects come from
## data/relics.json. The battle engine asks this autoload for multipliers
## instead of knowing any relic.

const MAX_BLESSINGS := 3


func carried() -> Array:
	return GameState.relics


func has(id: String) -> bool:
	return id in GameState.relics


func has_curse(id: String) -> bool:
	return GameState.curses.any(func(c): return c.id == id)


func _effects() -> Array:
	var out := []
	for id in GameState.relics:
		out.append(Data.relics.get(id, {}))
	for c in GameState.curses:
		out.append(Data.relics.get(c.id, {}))
	return out


## Puts a curse on you (or restarts it). Curses don't use blessing slots.
func add_curse(id: String) -> void:
	GameState.curses = GameState.curses.filter(func(c): return c.id != id)
	GameState.curses.append({"id": id, "battles": int(Data.relics[id].get("battles", 1)), "wins": 0})


## Called after every battle. Counts curses down and returns lines to show
## (curses ending, the Silbón's reward...).
func battle_finished(won: bool) -> Array:
	var lines := []
	for c in GameState.curses.duplicate():
		var r: Dictionary = Data.relics.get(c.id, {})
		c.battles -= 1
		if won:
			c.wins += 1
		if won and r.has("on_win"):
			GameState.curses.erase(c)
			lines.append(tr("CURSE_WON_" + c.id.to_upper()))
			add_curse(r.on_win)
			lines.append_array(_win_evolutions(float(r.get("win_evolve_chance", 0.0))))
			continue
		if c.battles > 0:
			continue
		GameState.curses.erase(c)
		if r.has("win_all") and c.wins >= int(r.get("battles", 1)):
			lines.append(tr("CURSE_WON_" + c.id.to_upper()))
			pick(r.win_all)
		elif r.has("then"):
			add_curse(r.then)
			lines.append(tr("CURSE_THEN_" + c.id.to_upper()))
		else:
			lines.append(tr("CURSE_ENDED").format({"name": tr("RELIC_" + c.id.to_upper())}))
	return lines


func _win_evolutions(chance: float) -> Array:
	var lines := []
	for m in GameState.party:
		var evo: Dictionary = m.evolution()
		if evo.is_empty() or m.fainted() or randf() >= chance:
			continue
		var old_name: String = m.display_name()
		m.evolve_into(evo.into)
		GameState.mark_caught(evo.into)
		lines.append(tr("EVOLVED").format({"name": old_name, "species": m.display_name()}))
	return lines


## Adds a blessing. Instant ones apply now and aren't kept. Returns lines to show.
func pick(id: String) -> Array:
	var r: Dictionary = Data.relics.get(id, {})
	var lines := []
	if r.get("instant", false):
		var on_pick: Dictionary = r.get("on_pick", {})
		if on_pick.has("level_up"):
			var targets := GameState.party.slice(0, int(on_pick.get("targets", 1)))
			for m in targets:
				for i in int(on_pick.level_up):
					m.level_up()
					m.xp = Monster.xp_for_level(m.level)
				lines.append(tr("RELIC_LEVEL_UP").format({"name": m.display_name(), "level": m.level}))
		return lines
	if GameState.relics.size() >= MAX_BLESSINGS:
		GameState.relics.pop_front()
	GameState.relics.append(id)
	return lines


## Random offer of n blessings you don't already carry (and that are for you).
func offer(pool: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var choices := pool.filter(_offerable)
	var out := []
	while out.size() < n and not choices.is_empty():
		out.append(choices.pop_at(rng.randi_range(0, choices.size() - 1)))
	return out


func _offerable(id: String) -> bool:
	return not has(id) and Data.relics.get(id, {}).get("only", GameState.player_id) == GameState.player_id


func speed_multiplier() -> float:
	var m := 1.0
	for r in _effects():
		m *= float(r.get("speed_multiplier", 1.0))
	return m


func crit_chance(base: float) -> float:
	var c := base
	for r in _effects():
		c += float(r.get("crit_chance_add", 0.0))
	return minf(c, 1.0)


func crit_multiplier(base: float) -> float:
	var m := base
	for r in _effects():
		m = maxf(m, float(r.get("crit_multiplier", 0.0)))
	return m


func damage_multiplier(move_type: String) -> float:
	var m := 1.0
	for r in _effects():
		m *= float(r.get("type_damage", {}).get(move_type, 1.0))
	return m


func tipsy_chance() -> float:
	var c := 0.0
	for r in _effects():
		c += float(r.get("tipsy_chance", 0.0))
	return c


func heal_after_win() -> float:
	var h := 0.0
	for r in _effects():
		h += float(r.get("heal_after_win", 0.0))
	return h


func endures_once() -> bool:
	return _any("endure_once")


func cures_status_once() -> bool:
	return _any("cure_status_once")


func volt_fails_turn1() -> bool:
	return _any("volt_fails_turn1")


func moves_last_turn1() -> bool:
	return _any("move_last_turn1")


func can_flee() -> bool:
	return not _any("no_flee")


## Your team's attack, defense and speed (El Silbón: 0.5, then 1.5).
func team_stat_multiplier() -> float:
	var m := 1.0
	for r in _effects():
		m *= float(r.get("team_stats", 1.0))
	return m


func damage_taken_multiplier() -> float:
	var m := 1.0
	for r in _effects():
		m *= float(r.get("damage_taken", 1.0))
	return m


func stat_swap_chance() -> float:
	var c := 0.0
	for r in _effects():
		c += float(r.get("stat_swap_chance", 0.0))
	return c


func _any(key: String) -> bool:
	return _effects().any(func(r): return r.get(key, false))
