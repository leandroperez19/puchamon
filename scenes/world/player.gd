class_name Player
extends Actor
## The character you control. Asks the map whether a cell is free and tells it
## after every step (warps, wild encounters) and when you press A (talk/read).

signal stepped(cell: Vector2i)
signal interact(cell: Vector2i)

const WALK_TIME := 0.18
const RUN_TIME := 0.1

## Returns true if the cell can't be entered. Set by the map.
var is_blocked: Callable = func(_c: Vector2i) -> bool: return false
## While true (dialog, battle, menu, cutscene) input is ignored.
var frozen := false


func _process(_delta: float) -> void:
	if not can_act():
		return
	var dir := Controls.move_vector()
	if dir == Vector2i.ZERO:
		return
	var name_ := Actor.dir_name(dir)
	if name_ != facing:
		face(name_)
	var target := cell + dir
	if is_blocked.call(target):
		return
	await step_to(target, RUN_TIME if Input.is_action_pressed("run") else WALK_TIME)
	stepped.emit(cell)


## False while walking, frozen, in a dialog, or while the screen fades to
## another area (pressing A then would start an event on a map that's leaving).
func can_act() -> bool:
	return not (moving or frozen or Dialog.active or SceneRouter.is_busy())


func _unhandled_input(event: InputEvent) -> void:
	if not can_act():
		return
	if event.is_action_pressed("accept"):
		get_viewport().set_input_as_handled()
		interact.emit(facing_cell())
