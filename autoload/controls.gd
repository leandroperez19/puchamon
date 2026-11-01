extends Node
## Registers the game's input actions in code, so they live in version control
## as readable text instead of serialized events in project.godot.
## Touch buttons (scenes/ui/touch_controls.gd) press these same actions.

const ACTIONS := {
	"move_up": [KEY_UP, KEY_W],
	"move_down": [KEY_DOWN, KEY_S],
	"move_left": [KEY_LEFT, KEY_A],
	"move_right": [KEY_RIGHT, KEY_D],
	"accept": [KEY_Z, KEY_ENTER, KEY_SPACE],
	"cancel": [KEY_X, KEY_ESCAPE, KEY_BACKSPACE],
	"menu": [KEY_C, KEY_TAB],
	"run": [KEY_SHIFT],
}

const PAD_BUTTONS := {
	"move_up": JOY_BUTTON_DPAD_UP,
	"move_down": JOY_BUTTON_DPAD_DOWN,
	"move_left": JOY_BUTTON_DPAD_LEFT,
	"move_right": JOY_BUTTON_DPAD_RIGHT,
	"accept": JOY_BUTTON_A,
	"cancel": JOY_BUTTON_B,
	"menu": JOY_BUTTON_START,
	"run": JOY_BUTTON_X,
}


## Game actions that also drive Godot's built-in menu focus (ui_*), so menus
## work with WASD/Z/X, a gamepad and the touch D-pad, not only arrows/Enter.
const UI_MIRROR := {
	"move_up": "ui_up",
	"move_down": "ui_down",
	"move_left": "ui_left",
	"move_right": "ui_right",
	"accept": "ui_accept",
	"cancel": "ui_cancel",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.3)
		for key in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
			if UI_MIRROR.has(action):
				InputMap.action_add_event(UI_MIRROR[action], ev.duplicate())
		var pad := InputEventJoypadButton.new()
		pad.button_index = PAD_BUTTONS[action]
		InputMap.action_add_event(action, pad)


## Touch buttons send InputEventAction("move_up"), which menus ignore; re-send
## them as the matching ui_* action.
func _input(event: InputEvent) -> void:
	if event is InputEventAction and UI_MIRROR.has(event.action):
		var mirrored := InputEventAction.new()
		mirrored.action = UI_MIRROR[event.action]
		mirrored.pressed = event.pressed
		Input.parse_input_event(mirrored)


## Direction currently held, as a unit grid vector (no diagonals).
func move_vector() -> Vector2i:
	if Input.is_action_pressed("move_up"):
		return Vector2i.UP
	if Input.is_action_pressed("move_down"):
		return Vector2i.DOWN
	if Input.is_action_pressed("move_left"):
		return Vector2i.LEFT
	if Input.is_action_pressed("move_right"):
		return Vector2i.RIGHT
	return Vector2i.ZERO
