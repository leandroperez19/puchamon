class_name Actor
extends Node2D
## Anything that stands on the grid with a 3x4 walk sheet: the player and NPCs.

const TILE := 16
## Walk sheet layout (tools/slice_sheet.gd): columns step-a, stand, step-b;
## rows down, left, right, up.
const ROWS := {"down": 0, "left": 1, "right": 2, "up": 3}
const STAND := 1
const DIRS := {"down": Vector2i.DOWN, "up": Vector2i.UP, "left": Vector2i.LEFT, "right": Vector2i.RIGHT}
## Generated looks for people without art yet: [outfit color, hair color].
const LOOKS := {
	"lady": ["e76f51", "6d4c41"],
	"oldman": ["8d99ae", "dee2e6"],
	"kid": ["4361ee", "212529"],
	"lubinoso": ["ff8fab", "3d2c2e"],
	"bonaldes": ["2a9d8f", "1b1b1b"],
	"portu": ["f1faee", "343a40"],
	"boatman": ["e9c46a", "5e503f"],
	"fisher": ["2a9d8f", "6c584c"],
	"river_girl": ["f4a261", "3d2c2e"],
	"primitivo": ["d62828", "adb5bd"],
	"manuel": ["457b9d", "1d3557"],
	"vendor": ["343a40", "212529"],
	"phone_guy": ["8338ec", "212529"],
	"ziuling": ["ffafcc", "1b1b1b"],
	"perra": ["c9a26b", "7f5539"],
	"ruben": ["06d6a0", "3d2c2e"],
	"rafa": ["ef476f", "3d2c2e"],
	"coplero": ["f1faee", "6d4c41"],
	"mototaxi": ["118ab2", "212529"],
	"diablo": ["1b1b1b", "9d0208"],
	"cachapera": ["ffd166", "6d4c41"],
	"gallero": ["bc4749", "3d2c2e"],
	"pajarero": ["6a994e", "6d4c41"],
	"excursionista": ["e76f51", "212529"],
	"fresera": ["ff8fab", "3d2c2e"],
	"gocho": ["8d99ae", "212529"],
	"ciclista": ["06d6a0", "212529"],
	"camionero": ["457b9d", "6d4c41"],
	# Fe y Alegría (placeholders until their art exists).
	"marjan": ["7b2cbf", "3d2c2e"],
	"guache": ["f4a261", "212529"],
	"tio_manuel": ["e9ecef", "343a40"],
	"valecillo": ["4361ee", "6c584c"],
	"oscar": ["2a9d8f", "212529"],
	"cristancho": ["bc6c25", "3d2c2e"],
	"carmelo": ["588157", "6d4c41"],
	"carmen": ["e5989b", "3d2c2e"],
	"jesus_malo": ["e63946", "212529"],
	"yisu": ["f1faee", "1d3557"],
	# G8 Land (placeholders until their art exists).
	"jorge": ["264653", "212529"],
	"parapentista": ["ffb703", "6d4c41"],
	"chofer": ["2d6a4f", "343a40"],
	"pastelera": ["ffafcc", "3d2c2e"],
	"profesor": ["6c757d", "dee2e6"],
	"hincha": ["ffd60a", "111111"],
	"pimpinero": ["e85d04", "212529"],
	"turista": ["48cae4", "6d4c41"],
}

var cell := Vector2i.ZERO
var facing := "down"
var moving := false
var sprite: Sprite2D
var _next_foot := 0


func _init() -> void:
	sprite = Sprite2D.new()
	sprite.position = Vector2(8, 0)
	sprite.hframes = 3
	sprite.vframes = 4
	add_child(sprite)


## look: a friend id ("pollo"), a generated look ("lady"), or any id with art.
func set_look(look: String) -> void:
	var sheet := Data.walk_sheet(look)
	if sheet == null:
		var colors: Array = LOOKS.get(look, ["adb5bd", "343a40"])
		sheet = Placeholders.person(Color(colors[0]), Color(colors[1]))
	sprite.texture = sheet
	_set_frame(STAND)


func place(at: Vector2i, dir := "down") -> void:
	cell = at
	position = Vector2(cell * TILE)
	face(dir)


func face(dir: String) -> void:
	facing = dir
	_set_frame(STAND)


func face_towards(other: Vector2i) -> void:
	var d := other - cell
	if absi(d.x) > absi(d.y):
		face("right" if d.x > 0 else "left")
	else:
		face("down" if d.y > 0 else "up")


func facing_cell() -> Vector2i:
	return cell + DIRS[facing]


func step_to(target: Vector2i, duration: float) -> void:
	moving = true
	cell = target
	# Alternate feet each step: stride frame for the first half, then stand.
	_set_frame(2 if _next_foot else 0)
	_next_foot = 1 - _next_foot
	var tween := create_tween()
	tween.tween_property(self, "position", Vector2(cell * TILE), duration)
	tween.parallel().tween_callback(_set_frame.bind(STAND)).set_delay(duration * 0.5)
	await tween.finished
	moving = false


func _set_frame(column: int) -> void:
	sprite.frame_coords = Vector2i(column, ROWS[facing])


static func dir_name(v: Vector2i) -> String:
	for k in DIRS:
		if DIRS[k] == v:
			return k
	return "down"
