extends Node2D
## Grid-based 4-direction movement. One step = one 16 px tile.

signal stepped(cell: Vector2i)

const TILE := 16
const WALK_TIME := 0.18
const RUN_TIME := 0.1
## Fallback for characters without a walk sheet yet: the old ~500 px single
## frames, shrunk to this height.
const FALLBACK_HEIGHT := 32.0
## Walk sheet layout (tools/slice_sheet.gd): columns step-a, stand, step-b;
## rows down, left, right, up.
const ROWS := {"down": 0, "left": 1, "right": 2, "up": 3}
const STAND := 1

@export var character_id := "crispo"

var cell := Vector2i.ZERO
var facing := "down"
var bounds := Rect2i(0, 0, 30, 16)
var _moving := false
var _has_sheet := false
var _next_foot := 0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	position = Vector2(cell * TILE)
	_refresh_sprite()


func set_character(id: String) -> void:
	character_id = id
	_refresh_sprite()


func _process(_delta: float) -> void:
	if _moving:
		return
	var dir := Controls.move_vector()
	if dir == Vector2i.ZERO:
		return
	if _facing_name(dir) != facing:
		facing = _facing_name(dir)
		_refresh_sprite()
	var target := cell + dir
	if bounds.has_point(target):
		_step_to(target)


func _step_to(target: Vector2i) -> void:
	_moving = true
	cell = target
	var t := RUN_TIME if Input.is_action_pressed("run") else WALK_TIME
	# Alternate feet each step: stride frame for the first half, then stand.
	_set_frame(2 if _next_foot else 0)
	_next_foot = 1 - _next_foot
	var tween := create_tween()
	tween.tween_property(self, "position", Vector2(cell * TILE), t)
	tween.parallel().tween_callback(_set_frame.bind(STAND)).set_delay(t * 0.5)
	await tween.finished
	_moving = false
	stepped.emit(cell)


func _set_frame(column: int) -> void:
	if _has_sheet:
		sprite.frame_coords = Vector2i(column, ROWS[facing])


func _refresh_sprite() -> void:
	if sprite == null:
		return
	var sheet := Data.walk_sheet(character_id)
	_has_sheet = sheet != null
	if _has_sheet:
		sprite.texture = sheet
		sprite.hframes = 3
		sprite.vframes = 4
		sprite.scale = Vector2.ONE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_set_frame(STAND)
	else:
		var tex := Data.character_texture(character_id, facing)
		sprite.texture = tex
		sprite.hframes = 1
		sprite.vframes = 1
		var s := FALLBACK_HEIGHT / tex.get_height()
		sprite.scale = Vector2(s, s)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


static func _facing_name(dir: Vector2i) -> String:
	match dir:
		Vector2i.UP:
			return "up"
		Vector2i.LEFT:
			return "left"
		Vector2i.RIGHT:
			return "right"
	return "down"
