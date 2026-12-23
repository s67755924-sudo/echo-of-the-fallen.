extends CanvasLayer

signal echo_pressed(kind: int)
signal interact_pressed
signal pause_requested
signal resume_requested
signal restart_requested

var energy_label: Label
var focus_label: Label
var hearing_label: Label
var health_label: Label
var message_label: Label
var objective_label: Label
var pause_layer: Control
var _message_timer := 0.0

func _ready() -> void:
	_build_ui()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		pause_requested.emit()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0:
			message_label.text = "Слушай тишину. Она тоже что-то помнит."

func update_status(energy: float, focus: float, hearing: float, health: float) -> void:
	energy_label.text = "ЭНЕРГИЯ  %02d%%" % roundi(energy)
	focus_label.text = "ФОКУС  %02d%%" % roundi(focus)
	hearing_label.text = "СЛУХ  %02d%%" % roundi(hearing)
	health_label.text = "ЦЕЛОСТНОСТЬ  %02d%%" % roundi(health)

func set_objective(value: String) -> void:
	if is_instance_valid(objective_label):
		objective_label.text = value

func show_message(value: String, seconds := 3.5) -> void:
	message_label.text = value
	_message_timer = seconds

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)
	var pause_button := Button.new()
	pause_button.text = "⚙"
	pause_button.position = Vector2(630, 24)
	pause_button.size = Vector2(64, 58)
	pause_button.add_theme_font_size_override("font_size", 26)
	_style_button(pause_button)
	pause_button.pressed.connect(func(): pause_requested.emit())
	root.add_child(pause_button)
	var top := PanelContainer.new()
	top.position = Vector2(24, 22)
	top.size = Vector2(390, 142)
	_style_panel(top)
	root.add_child(top)
	objective_label = _make_label("ЦЕЛЬ  ·  Найди три резонатора.", 13, Color("#c7b6cd"))
	objective_label.position = Vector2(34, 174)
	objective_label.size = Vector2(650, 42)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(objective_label)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 6)
	top.add_child(stats)
	energy_label = _make_label("ЭНЕРГИЯ  100%", 16, Color("#e8d9ef"))
	focus_label = _make_label("ФОКУС  100%", 15, Color("#bca8d2"))
	hearing_label = _make_label("СЛУХ  000%", 15, Color("#a9d8e6"))
	health_label = _make_label("ЦЕЛОСТНОСТЬ  100%", 15, Color("#d99b9b"))
	stats.add_child(energy_label)
	stats.add_child(focus_label)
	stats.add_child(hearing_label)
	stats.add_child(health_label)
	message_label = _make_label("Слушай тишину. Она тоже что-то помнит.", 16, Color("#e5dbe8"))
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.position = Vector2(30, 1000)
	message_label.size = Vector2(660, 70)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(message_label)
	_add_action_button(root, "ЭХО I", Vector2(475, 1080), 0)
	_add_action_button(root, "ЭХО II", Vector2(475, 1138), 1)
	_add_action_button(root, "ЭХО III", Vector2(475, 1196), 2)
	_add_move_button(root, "↑", Vector2(112, 1080), "move_up")
	_add_move_button(root, "←", Vector2(42, 1145), "move_left")
	_add_move_button(root, "↓", Vector2(112, 1145), "move_down")
	_add_move_button(root, "→", Vector2(182, 1145), "move_right")
	var interact := Button.new()
	interact.text = "ВЗАИМОДЕЙСТВИЕ"
	interact.position = Vector2(250, 1145)
	interact.size = Vector2(205, 58)
	interact.add_theme_font_size_override("font_size", 14)
	_style_button(interact)
	interact.pressed.connect(func(): interact_pressed.emit())
	root.add_child(interact)
	_build_pause_menu(root)

func _build_pause_menu(root: Control) -> void:
	pause_layer = Control.new()
	pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.visible = false
	root.add_child(pause_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.01, 0.025, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(shade)
	var panel := PanelContainer.new()
	panel.position = Vector2(115, 390)
	panel.size = Vector2(490, 420)
	_style_panel(panel)
	pause_layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	panel.add_child(column)
	var heading := _make_label("ПАУЗА", 30, Color("#e0d1e4"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var resume := Button.new()
	resume.text = "ПРОДОЛЖИТЬ"
	resume.custom_minimum_size = Vector2(0, 58)
	_style_button(resume)
	resume.pressed.connect(func(): resume_requested.emit())
	column.add_child(resume)
	var restart := Button.new()
	restart.text = "НАЧАТЬ ГЛАВУ ЗАНОВО"
	restart.custom_minimum_size = Vector2(0, 58)
	_style_button(restart)
	restart.pressed.connect(func(): restart_requested.emit())
	column.add_child(restart)
	var note := _make_label("Прогресс сохраняется после важных воспоминаний.", 13, Color("#a997b0"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)

func show_pause() -> void:
	pause_layer.visible = true

func hide_pause() -> void:
	pause_layer.visible = false

func _make_label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _style_panel(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.027, 0.05, 0.88)
	style.border_color = Color("#76627f")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)

func _add_action_button(root: Control, title: String, pos: Vector2, kind: int) -> void:
	var button := Button.new()
	button.text = title
	button.position = pos
	button.size = Vector2(150, 48)
	button.add_theme_font_size_override("font_size", 17)
	_style_button(button)
	button.pressed.connect(func(): echo_pressed.emit(kind))
	root.add_child(button)

func _add_move_button(root: Control, title: String, pos: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = title
	button.position = pos
	button.size = Vector2(64, 58)
	button.add_theme_font_size_override("font_size", 23)
	_style_button(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	root.add_child(button)

func _style_button(button: Button) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.1, 0.9)
	style.border_color = Color("#a58bb0")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = Color(0.19, 0.13, 0.22, 0.95)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
