extends CanvasLayer

signal finished

var _lines: Array = []
var _index := 0
var _typing := false
var _char_clock := 0.0
var _active := false
var _panel: PanelContainer
var _speaker: Label
var _body: Label
var _hint: Label
var _advance: Button

func _ready() -> void:
	_build()
	visible = false

func show_lines(lines: Array) -> void:
	_lines = lines.duplicate(true)
	_index = 0
	_active = not _lines.is_empty()
	visible = _active
	if _active:
		_show_current()

func is_active() -> bool:
	return _active

func _process(delta: float) -> void:
	if not _typing:
		return
	_char_clock += delta
	if _char_clock >= 0.026:
		_char_clock = 0.0
		_body.visible_characters += 1
		if _body.visible_characters >= _body.get_total_character_count():
			_typing = false
			_hint.text = "КОСНИСЬ, ЧТОБЫ ПРОДОЛЖИТЬ  ▾"

func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			_advance_line()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.pressed:
		_advance_line()
		get_viewport().set_input_as_handled()

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.01, 0.025, 0.58)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.045
	_panel.anchor_right = 0.955
	_panel.anchor_top = 0.70
	_panel.anchor_bottom = 0.965
	_panel.offset_left = 0
	_panel.offset_right = 0
	_panel.offset_top = 0
	_panel.offset_bottom = 0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.025, 0.045, 0.97)
	style.border_color = Color("#8b7890")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 16
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_panel.add_child(column)
	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 17)
	_speaker.add_theme_color_override("font_color", Color("#d9c5df"))
	column.add_child(_speaker)
	var separator := HSeparator.new()
	separator.add_theme_color_override("separator", Color("#65516e"))
	column.add_child(separator)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 20)
	_body.add_theme_color_override("font_color", Color("#eee5ed"))
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(footer)
	_hint = Label.new()
	_hint.text = "..."
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", Color("#a18ca8"))
	footer.add_child(_hint)
	_advance = Button.new()
	_advance.text = "ДАЛЕЕ  ›"
	_advance.custom_minimum_size = Vector2(130, 42)
	_advance.pressed.connect(_advance_line)
	footer.add_child(_advance)

func _show_current() -> void:
	if _index >= _lines.size():
		_finish()
		return
	var line: Dictionary = _lines[_index]
	_speaker.text = str(line.get("speaker", ""))
	_body.text = str(line.get("text", ""))
	_body.visible_characters = 0
	_typing = true
	_char_clock = 0.0
	_hint.text = "..."
	_advance.text = "ПРОПУСТИТЬ"

func _advance_line() -> void:
	if not _active:
		return
	if _typing:
		_body.visible_characters = -1
		_typing = false
		_hint.text = "КОСНИСЬ, ЧТОБЫ ПРОДОЛЖИТЬ  ▾"
		_advance.text = "ДАЛЕЕ  ›"
		return
	_index += 1
	if _index >= _lines.size():
		_finish()
	else:
		_show_current()

func _finish() -> void:
	_active = false
	visible = false
	finished.emit()
