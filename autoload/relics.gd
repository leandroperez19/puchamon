extends Node
## Blessings and curses (plan section 2.4). M0 stub: the hook API the battle
## engine will call. Relic data (.tres) and the pick-1-of-3 screen arrive in M1.

const MAX_BLESSINGS := 3


## Lets every carried relic and active curse adjust a value, e.g.
## Relics.modify("modify_damage", 42.0, {"move_type": "volt"}).
func modify(_hook: String, value: float, _context := {}) -> float:
	return value


func emit_hook(_hook: String, _context := {}) -> void:
	pass
