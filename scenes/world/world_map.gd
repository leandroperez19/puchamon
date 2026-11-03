class_name WorldMap
extends Node2D
## One map scene for every area. Which area it shows comes from GameState.map
## (data/maps/<id>.json): tiles, warps, NPCs, signs and wild encounters.
## Story logic lives in autoload/events.gd; this node only runs the world.

const SCENE := "res://scenes/world/world_map.tscn"
const ENCOUNTER_CHANCE := 0.12
const VIEW := Vector2i(480, 270)
const NIGHT_TINT := Color(0.33, 0.39, 0.7)
const CAVE_TINT := Color(0.42, 0.38, 0.36)

var id := ""
var data := {}
var rows: Array = []
var player: Player
var npcs := {}
var things := {}
var warps := {}
## Cells that run an event when you step on them (map "triggers").
var triggers := {}
var rng := RandomNumberGenerator.new()

var _entities: Node2D


## The whole world is night from the Silbón's first whistle (entering the
## night savanna) until you beat the Devil at dawn. Interiors stay lit.
static func world_is_night() -> bool:
	return GameState.flag("route3_visited") and not GameState.flag("beat_diablo")


## Changes area with a fade. Also used by events (warps, blackout, game load).
static func go(map_id: String, at: Vector2i, facing := "down") -> void:
	GameState.map = map_id
	GameState.position = at
	GameState.facing = facing
	SaveManager.autosave()
	SceneRouter.go_to(SCENE)


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	id = GameState.map
	data = Data._load_json("res://data/maps/%s.json" % id)
	rows = data.get("rows", [])
	# Night maps turn to day for good once their "day_after" flag is set (the
	# night savanna dawns when you beat the Devil), with their "day_music".
	if data.get("night", false) and GameState.flag(data.get("day_after", "-")):
		data.night = false
		data.music = data.get("day_music", data.get("music", ""))
	_close_gates()
	var ground := TileMapLayer.new()
	var overlay := TileMapLayer.new()
	add_child(ground)
	add_child(overlay)
	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	add_child(_entities)
	Tiles.render(self, ground, overlay, _entities)
	for w in data.get("warps", []):
		warps[Vector2i(w.at[0], w.at[1])] = w
	for t in data.get("triggers", []):
		for cell in t.cells:
			triggers[Vector2i(cell[0], cell[1])] = t.event
	# Night maps get a dark blue tint (the dialog and menus aren't affected).
	if data.get("cave", false):
		var dark := CanvasModulate.new()
		dark.color = CAVE_TINT
		add_child(dark)
	elif data.get("night", false) or (world_is_night() and not rows.any(func(r): return "X" in r)):
		var tint := CanvasModulate.new()
		tint.color = NIGHT_TINT
		add_child(tint)
	for t in data.get("things", []):
		things[Vector2i(t.at[0], t.at[1])] = t.event
	for g in data.get("gates", []):
		if not GameState.flag(g.flag):
			for cell in g.cells:
				things[Vector2i(cell[0], cell[1])] = g.event
	for n in data.get("npcs", []):
		if GameState.player_id not in n.get("hide_for", []) and not GameState.flag(n.get("gone_after", "-")):
			_spawn_npc(n)
	_spawn_player()
	add_child(load("res://scenes/ui/touch_controls.gd").new())
	Audio.play_music(data.get("music", ""))
	player.frozen = true
	await get_tree().process_frame
	if data.has("on_enter"):
		await Events.run(data.on_enter, self)
	if GameState.flag("_woke_up_after_blackout"):
		GameState.set_flag("_woke_up_after_blackout", false)
		await Dialog.say("BLACKOUT_WAKE")
	player.frozen = false


## Gates: cells that stay blocked (a rock, "R") until a story flag is set,
## e.g. Route 1's roadblock opens with the first chapa.
func _close_gates() -> void:
	for g in data.get("gates", []):
		if GameState.flag(g.flag):
			continue
		for cell in g.cells:
			var row: String = rows[cell[1]]
			rows[cell[1]] = row.substr(0, cell[0]) + g.get("closed", "R") + row.substr(cell[0] + 1)


func size_cells() -> Vector2i:
	return Vector2i(rows[0].length() if rows.size() else 0, rows.size())


func tile(c: Vector2i) -> String:
	if c.y < 0 or c.y >= rows.size() or c.x < 0 or c.x >= rows[c.y].length():
		return "T"
	return rows[c.y][c.x]


func _spawn_npc(n: Dictionary) -> void:
	var look: String = n.get("look", "")
	if look.begins_with("leader:"):
		look = Data.leaders_for(GameState.player_id)[int(look.split(":")[1])]
	var a := Actor.new()
	a.set_look(look)
	a.place(Vector2i(n.at[0], n.at[1]), n.get("facing", "down"))
	a.set_meta("event", n.get("event", ""))
	a.set_meta("look", look)
	a.name = n.get("id", "npc")
	_entities.add_child(a)
	npcs[a.cell] = a


func _spawn_player() -> void:
	player = Player.new()
	player.set_look(GameState.player_id)
	player.place(GameState.position, GameState.facing)
	player.is_blocked = is_blocked
	player.stepped.connect(_on_stepped)
	player.interact.connect(_on_interact)
	_entities.add_child(player)
	var cam := Camera2D.new()
	cam.position = Vector2(8, 8)
	var px := size_cells() * Tiles.SIZE
	# Small rooms are centered on screen instead of scrolling.
	cam.limit_left = mini(0, (px.x - VIEW.x) / 2)
	cam.limit_right = cam.limit_left + maxi(px.x, VIEW.x)
	cam.limit_top = mini(0, (px.y - VIEW.y) / 2)
	cam.limit_bottom = cam.limit_top + maxi(px.y, VIEW.y)
	player.add_child(cam)


func is_blocked(c: Vector2i) -> bool:
	var ch := tile(c)
	if ch == "D" and not warps.has(c):
		return true
	return Tiles.blocks(ch) or npcs.has(c)


func _on_stepped(c: Vector2i) -> void:
	GameState.position = c
	GameState.facing = player.facing
	if warps.has(c):
		var w: Dictionary = warps[c]
		player.frozen = true
		Audio.play_sfx("door")
		WorldMap.go(w.to, Vector2i(w.spawn[0], w.spawn[1]), w.get("facing", "down"))
		return
	if triggers.has(c):
		await run_event(triggers[c])
		return
	# Wild Puchamon live in tall grass, and anywhere off the road in a cave.
	var wild_spot: bool = tile(c) == "," or (data.get("cave", false) and tile(c) == ".")
	if wild_spot and data.has("encounters") and rng.randf() < ENCOUNTER_CHANCE:
		var pick := Data.random_encounter(data.encounters, rng)
		await wild_battle(pick[0], pick[1])


func _on_interact(c: Vector2i) -> void:
	# Talk across a counter (the nurse stands behind one).
	if tile(c) == "C":
		c += player.facing_cell() - player.cell
	if npcs.has(c):
		var npc: Actor = npcs[c]
		npc.face_towards(player.cell)
		await run_event(npc.get_meta("event"), npc)
	elif things.has(c):
		await run_event(things[c])


func run_event(event_id: String, npc: Actor = null) -> void:
	player.frozen = true
	await Events.run(event_id, self, npc)
	if is_instance_valid(player):
		player.frozen = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") and player.can_act():
		get_viewport().set_input_as_handled()
		player.frozen = true
		await PauseMenu.open(self)
		if is_instance_valid(player):
			player.frozen = false


# ---------------------------------------------------------------- battles

func wild_battle(species_id: String, level: int) -> int:
	player.frozen = true
	var outcome: int = await BattleScene.run(self, BattleEngine.wild(species_id, level, rng))
	return await _after_battle(outcome)


## trainer: {name, team, reward}; sprite_id picks the trainer picture.
func trainer_battle(trainer: Dictionary, sprite_id: String) -> int:
	player.frozen = true
	var outcome: int = await BattleScene.run(self, BattleEngine.against(trainer, rng), sprite_id)
	return await _after_battle(outcome)


func _after_battle(outcome: int) -> int:
	Audio.play_music(data.get("music", ""))
	var won := outcome in [BattleEngine.Outcome.WON, BattleEngine.Outcome.CAUGHT]
	var curse_lines := Relics.battle_finished(won)
	if outcome == BattleEngine.Outcome.LOST:
		blackout()
	else:
		for line in curse_lines:
			await Dialog.say(line)
		SaveManager.autosave()
		player.frozen = false
	return outcome


## Lost every battle: pay half your money, wake up healed at the last center
## you visited (the Avenida Unda one if you haven't been to any yet).
func blackout() -> void:
	GameState.money /= 2
	GameState.heal_party()
	GameState.set_flag("_woke_up_after_blackout")
	var r: Dictionary = GameState.respawn
	WorldMap.go(r.map, Vector2i(r.position[0], r.position[1]), "up")
