# Touch controls (skill C6 style): a round see-through joystick on the left, round labelled buttons on the
# right for the game's own actions (left click = PUNCH, Space = JUMP, E = USE: talk, get in/out of the car,
# the ending menu; the meth key = METH), drag anywhere else on the right to look, and a pause button (P / Esc)
# that opens the pause_menu widget over the running game, as the original's Escape / P do.
# Everything is inset from the notch and home bar.
extends CanvasLayer

var game
var move := Vector2.ZERO
var can_use := false
var pad: Control
var font: Font
var stick_finger := -1
var look_finger := -1
var held := {}            # finger -> button name
var pressed := {}         # button name -> true while held
const R_STICK := 95.0
const BTN := {"PUNCH": 74.0, "JUMP": 52.0, "USE": 52.0, "METH": 46.0, "II": 34.0}

func _ready():
	layer = 10
	font = game.main.font
	pad = Control.new(); pad.set_anchors_preset(Control.PRESET_FULL_RECT); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad); add_child(pad)

func _size() -> Vector2: return pad.get_viewport_rect().size
func _inset() -> float: return _size().x * 0.075   # clear of the notch / Dynamic Island in landscape

func _centres() -> Dictionary:
	var s = _size(); var i = _inset(); var b = s.y - 40.0   # bottom margin clear of the home bar
	var r = s.x - i - 150.0   # right edge of the buttons: the UI widget's meth bag counter sits in the corner
	return {
		"STICK": Vector2(i + R_STICK + 10, b - R_STICK - 10),
		"PUNCH": Vector2(r - BTN.PUNCH, b - BTN.PUNCH - 30),
		"JUMP": Vector2(r - BTN.PUNCH * 2 - BTN.JUMP - 30, b - BTN.JUMP - 10),
		"USE": Vector2(r - BTN.PUNCH * 2 - BTN.USE - 20, b - BTN.JUMP * 2 - BTN.USE - 50),
		"METH": Vector2(r - BTN.METH - 20, b - BTN.PUNCH * 2 - BTN.METH - 80),
		"II": Vector2(s.x - i - BTN.II - 10, 84 + BTN.II),   # top right, under the widget's "+/- overdue meth money" note
	}

func _input(e):
	if get_tree().paused or not visible: return
	if e is InputEventScreenTouch:
		var c = _centres()
		if e.pressed and game.main.ui_takes(e.position): return   # a pause-menu button: the menu's own
		if e.pressed:
			for name in _shown():
				if e.position.distance_to(c[name]) <= BTN[name] + 12:
					held[e.index] = name; pressed[name] = true; _press(name); pad.queue_redraw(); return
			if e.position.x < _size().x * 0.45 and stick_finger == -1:
				stick_finger = e.index; _stick(e.position)
			elif look_finger == -1:
				look_finger = e.index
		else:
			if held.has(e.index): pressed.erase(held[e.index]); held.erase(e.index)
			if e.index == stick_finger: stick_finger = -1; move = Vector2.ZERO
			if e.index == look_finger: look_finger = -1
		pad.queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index == stick_finger: _stick(e.position); pad.queue_redraw()
		elif e.index == look_finger: game.look(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:   # hardware keyboard (and the Simulator)
		match e.keycode:
			KEY_E: game.use()
			KEY_SPACE: game.jump()
			KEY_F: game.use_meth()
			KEY_ESCAPE, KEY_P: game.pause()
			KEY_ENTER: game.punch()

# during a talk (movement disabled) only USE (which ends it) and pause are shown: the speech box needs the room
func _shown() -> Array:
	if game.disable_movement: return ["USE", "II"]
	return ["PUNCH", "JUMP", "USE", "METH", "II"]

func _stick(p: Vector2):
	move = ((p - _centres()["STICK"]) / R_STICK).limit_length(1.0)

func _press(name):
	match name:
		"PUNCH": game.punch()
		"JUMP": game.jump()
		"USE": game.use()
		"METH": game.use_meth()
		"II": game.pause()

func _process(_dt):
	pad.queue_redraw()

func _draw_pad():
	var c = _centres()
	var white = Color(1, 1, 1, 0.22); var edge = Color(1, 1, 1, 0.55)
	pad.draw_circle(c.STICK, R_STICK, white)
	pad.draw_arc(c.STICK, R_STICK, 0, TAU, 64, edge, 3.0, true)
	pad.draw_circle(c.STICK + move * R_STICK * 0.6, R_STICK * 0.42, Color(1, 1, 1, 0.5))
	for name in _shown():
		var r = BTN[name]; var on = pressed.has(name)
		var fill = Color(1, 1, 1, 0.45 if on else 0.22)
		if name == "USE" and can_use: fill = Color(1, 0.85, 0.2, 0.55)
		if name == "METH" and game.meth_bags >= 1.0: fill = Color(0.6, 0.9, 1.0, 0.4)
		pad.draw_circle(c[name], r, fill)
		pad.draw_arc(c[name], r, 0, TAU, 48, edge, 3.0, true)
		var label = name; var fs = 26 if r > 50 else 20
		var w = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		pad.draw_string_outline(font, c[name] + Vector2(-w / 2, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.7))
		pad.draw_string(font, c[name] + Vector2(-w / 2, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
