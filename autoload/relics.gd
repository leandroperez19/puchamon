extends Node
## Blessings and curses (plan section 2.4). What you carry lives in
## GameState.relics (ids); effects come from data/relics.json. The battle
## engine asks this autoload for multipliers instead of knowing any relic.

const MAX_BLESSINGS := 3


func carried() -> Array:
	return GameState.relics


func has(id: String) -> bool:
	return id in GameState.relics


func _effects() -> Array:
	var out := []
	for id in GameState.relics + GameState.curses:
		out.append(Data.relics.get(id, {}))
	return out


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


## Random offer of n blessings you don't already carry.
func offer(pool: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var choices := pool.filter(func(id): return not has(id))
	var out := []
	while out.size() < n and not choices.is_empty():
		out.append(choices.pop_at(rng.randi_range(0, choices.size() - 1)))
	return out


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
	return _effects().any(func(r): return r.get("endure_once", false))
