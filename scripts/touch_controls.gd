extends Control
## On-screen joystick and round buttons. Every finger is tracked separately,
## so the hero can run, jump and use the light at the same time.

signal jump_pressed
signal light_pressed
signal action_pressed

const STICK_RADIUS := 100.0
const DEAD_ZONE := 0.22
const RUN_ZONE := 0.8
const SIZES := {"light": 72.0, "jump": 66.0, "action": 60.0}

var axis := 0.0
var running := false
## Text under the action button; the button exists only when this is not empty.
var action_label := "":
	set(value):
		if action_label != value:
			action_label = value
			queue_redraw()
## 1 = the light is ready.
var light_charge := 1.0:
	set(value):
		if not is_equal_approx(light_charge, value):
			light_charge = value
			queue_redraw()

var _stick_finger := -1
var _stick_origin := Vector2.ZERO
var _stick_offset := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(release_all)
	resized.connect(queue_redraw)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_all()

func button_centre(id: String) -> Vector2:
	var view := get_viewport_rect().size
	match id:
		"light":
			return Vector2(view.x - 130.0, view.y - 150.0)
		"jump":
			return Vector2(view.x - 300.0, view.y - 100.0)
		_:
			return Vector2(view.x - 135.0, view.y - 330.0)

func release_all() -> void:
	_stick_finger = -1
	_stick_offset = Vector2.ZERO
	axis = 0.0
	running = false
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			press(event.index, event.position)
		else:
			release(event.index)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		drag(event.position)

func press(finger: int, point: Vector2) -> void:
	for id in SIZES:
		if id == "action" and action_label.is_empty():
			continue
		var radius: float = SIZES[id]
		if point.distance_to(button_centre(id)) <= radius * 1.2:
			if id == "jump":
				jump_pressed.emit()
			elif id == "light":
				light_pressed.emit()
			else:
				action_pressed.emit()
			return
	var view := get_viewport_rect().size
	if _stick_finger == -1 and point.x < view.x * 0.45 and point.y > view.y * 0.35:
		_stick_finger = finger
		_stick_origin = Vector2(maxf(point.x, STICK_RADIUS + 10.0), minf(point.y, view.y - STICK_RADIUS - 10.0))
		drag(point)

func drag(point: Vector2) -> void:
	_stick_offset = (point - _stick_origin).limit_length(STICK_RADIUS)
	var value := _stick_offset.x / STICK_RADIUS
	axis = 0.0 if absf(value) < DEAD_ZONE else signf(value)
	running = absf(value) >= RUN_ZONE
	queue_redraw()

func release(finger: int) -> void:
	if finger == _stick_finger:
		release_all()

func _draw() -> void:
	var view := get_viewport_rect().size
	var origin := _stick_origin if _stick_finger != -1 else Vector2(170.0, view.y - 150.0)
	var idle := 0.55 if _stick_finger == -1 else 1.0
	draw_circle(origin, STICK_RADIUS, Color(0.06, 0.04, 0.09, 0.35 * idle))
	draw_arc(origin, STICK_RADIUS, 0.0, TAU, 64, Color(0.8, 0.72, 0.85, 0.55 * idle), 3.0, true)
	draw_circle(origin + _stick_offset, 42.0, Color(0.86, 0.8, 0.9, 0.5 * idle))
	for side in [-1.0, 1.0]:
		var tip: Vector2 = origin + Vector2(side * (STICK_RADIUS - 16.0), 0)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(side * 8, 0),
			tip + Vector2(-side * 6, -11), tip + Vector2(-side * 6, 11)]), Color(1, 1, 1, 0.5 * idle))
	_draw_button("jump", "ПРЫЖОК", Color("#cdbfd6"))
	_draw_button("light", "СВЕТ", Color("#ffd99a"))
	if light_charge < 1.0:
		var centre := button_centre("light")
		draw_circle(centre, SIZES["light"] - 4.0, Color(0, 0, 0, 0.5))
		draw_arc(centre, SIZES["light"] + 7.0, -PI / 2.0, -PI / 2.0 + TAU * light_charge, 48,
			Color("#ffd99a"), 5.0, true)
	if not action_label.is_empty():
		_draw_button("action", action_label.to_upper(), Color("#a8d9e8"))

func _draw_button(id: String, caption: String, tint: Color) -> void:
	var centre := button_centre(id)
	var radius: float = SIZES[id]
	draw_circle(centre, radius, Color(0.06, 0.04, 0.09, 0.62))
	draw_arc(centre, radius, 0.0, TAU, 64, Color(tint, 0.9), 3.0, true)
	var font := get_theme_default_font()
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(font, centre + Vector2(-width * 0.5, 7.0), caption,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 19, tint)
