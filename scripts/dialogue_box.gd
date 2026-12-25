extends CanvasLayer
## Dialogue with a portrait and typewriter text. A tap anywhere moves on.

signal finished

const UI := preload("res://scripts/ui_kit.gd")
const Story := preload("res://scripts/story.gd")
const LETTER_TIME := 0.022
## Stops the touch that opened the dialogue from skipping its first line.
const INPUT_DELAY := 0.25

var _lines: Array = []
var _index := 0
var _active := false
var _clock := 0.0
var _age := 0.0
var _root: Control
var _portrait: TextureRect
var _speaker: Label
var _body: Label
var _hint: Label

func _ready() -> void:
	layer = 20
	_build()
	_root.visible = false

func is_active() -> bool:
	return _active

func show_dialogue(id: String) -> void:
	_lines = Story.DIALOGUES.get(id, [])
	_index = 0
	_age = 0.0
	_active = not _lines.is_empty()
	_root.visible = _active
	if _active:
		_show_line()
	else:
		finished.emit()

func close() -> void:
	_active = false
	_root.visible = false

func advance() -> void:
	if not _active:
		return
	if _body.visible_characters >= 0 and _body.visible_characters < _body.get_total_character_count():
		_body.visible_characters = -1
		return
	_index += 1
	if _index >= _lines.size():
		close()
		finished.emit()
	else:
		_show_line()

func _process(delta: float) -> void:
	if not _active:
		return
	_age += delta
	if _body.visible_characters < 0:
		return
	_clock += delta
	while _clock >= LETTER_TIME and _body.visible_characters < _body.get_total_character_count():
		_clock -= LETTER_TIME
		_body.visible_characters += 1

func _unhandled_input(event: InputEvent) -> void:
	if _active and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E] and _age > INPUT_DELAY:
			get_viewport().set_input_as_handled()
			advance()

func _on_tap(event: InputEvent) -> void:
	# Screen touches arrive here as emulated mouse clicks.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _age > INPUT_DELAY:
			advance()

func _show_line() -> void:
	var line: Array = _lines[_index]
	var who: String = line[0]
	_speaker.text = Story.NAMES.get(who, "")
	_portrait.texture = load("res://assets/portraits/%s.png" % who)
	_body.text = line[1]
	_body.visible_characters = 0
	_clock = 0.0
	_hint.text = "коснитесь экрана  ▸"

func _build() -> void:
	_root = Control.new()
	UI.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_tap)
	add_child(_root)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.08
	panel.anchor_right = 0.92
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -224.0
	panel.offset_bottom = -26.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.box(Color(0.035, 0.025, 0.05, 0.95), Color("#8b7890")))
	_root.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(160, 160)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)
	_speaker = UI.label("", 20, UI.GOLD)
	column.add_child(_speaker)
	_body = UI.label("", 25)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_body)
	_hint = UI.label("", 14, UI.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_hint)
