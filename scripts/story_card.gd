extends CanvasLayer
## Небольшая иллюстрация поверх игры с подписью. Касание — дальше.

signal finished

const UI := preload("res://scripts/ui_kit.gd")
## Stops the touch that opened the card from closing it at once.
const INPUT_DELAY := 0.6

var _root: Control
var _picture: TextureRect
var _caption: Label
var _age := 0.0

func _ready() -> void:
	layer = 22
	_build()
	_root.visible = false

func is_open() -> bool:
	return _root.visible

func show_card(picture: Texture2D, caption: String) -> void:
	_picture.texture = picture
	_caption.text = caption
	_age = 0.0
	_root.modulate.a = 0.0
	_root.visible = true
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.5)

func advance() -> void:
	if is_open() and _age > INPUT_DELAY:
		_root.visible = false
		finished.emit()

func _process(delta: float) -> void:
	_age += delta

func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			get_viewport().set_input_as_handled()
			advance()

func _on_tap(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()

func _build() -> void:
	_root = Control.new()
	UI.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_tap)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.01, 0.025, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2(520, 360)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_picture)
	_caption = UI.label("", 24)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_caption)
	var hint := UI.label("коснитесь экрана  ▸", 14, UI.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
