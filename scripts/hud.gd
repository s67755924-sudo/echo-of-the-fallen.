extends CanvasLayer
## Health of the soul, keys, objective, short messages and chapter titles.

signal map_pressed
signal pause_pressed

const UI := preload("res://scripts/ui_kit.gd")

var health := 3
var keys := 0
var key_count := 7

var _root: Control
var _icons: Control
var _place: Label
var _objective: Label
var _message: Label
var _card: Label
var _message_time := 0.0
var _card_tween: Tween

func _ready() -> void:
	layer = 10
	_root = Control.new()
	UI.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_icons = Control.new()
	UI.full_rect(_icons)
	_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icons.draw.connect(_draw_icons)
	_root.add_child(_icons)

	_place = _centred(UI.label("", 17, UI.GOLD), 18.0, 26.0)
	_objective = _centred(UI.label("", 19), 46.0, 56.0)
	_message = _centred(UI.label("", 22), 132.0, 80.0)
	_card = _centred(UI.label("", 40), 200.0, 130.0)
	_card.modulate.a = 0.0

	var row := HBoxContainer.new()
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.offset_left = -250.0
	row.offset_right = -24.0
	row.offset_top = 20.0
	row.offset_bottom = 78.0
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	_root.add_child(row)
	var map_button := UI.button("КАРТА", Vector2(118, 58), 17)
	map_button.pressed.connect(func(): map_pressed.emit())
	row.add_child(map_button)
	var pause_button := UI.button("II", Vector2(66, 58), 22)
	pause_button.pressed.connect(func(): pause_pressed.emit())
	row.add_child(pause_button)

## A label stretched across the middle of the screen.
func _centred(node: Label, top: float, height: float) -> Label:
	node.anchor_right = 1.0
	node.offset_left = 270.0
	node.offset_right = -270.0
	node.offset_top = top
	node.offset_bottom = top + height
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(node)
	return node

func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		_message.modulate.a = clampf(_message_time * 2.0, 0.0, 1.0)

func set_state(new_health: int, new_keys: int, total: int) -> void:
	health = new_health
	keys = new_keys
	key_count = total
	_icons.queue_redraw()

func set_place(text: String) -> void:
	_place.text = text

func set_objective(text: String) -> void:
	_objective.text = text

func objective() -> String:
	return _objective.text

func message(text: String, seconds := 4.0) -> void:
	_message.text = text
	_message_time = seconds
	_message.modulate.a = 1.0

func message_text() -> String:
	return _message.text

func title_card(text: String) -> void:
	_card.text = text
	if _card_tween != null and _card_tween.is_valid():
		_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(_card, "modulate:a", 1.0, 0.8)
	_card_tween.tween_interval(2.2)
	_card_tween.tween_property(_card, "modulate:a", 0.0, 1.0)

func _draw_icons() -> void:
	# Three flames of the soul.
	for i in range(3):
		var at := Vector2(46.0 + i * 46.0, 48.0)
		var alive := i < health
		var colour := Color("#ffd99a") if alive else Color(0.35, 0.3, 0.4, 0.8)
		if alive:
			_icons.draw_circle(at + Vector2(0, 4), 21.0, Color(1.0, 0.82, 0.5, 0.18))
		_icons.draw_colored_polygon(PackedVector2Array([
			at + Vector2(0, -20), at + Vector2(9, -5), at + Vector2(12, 7), at + Vector2(6, 16),
			at + Vector2(-6, 16), at + Vector2(-12, 7), at + Vector2(-8, -4)]), colour)
		_icons.draw_circle(at + Vector2(0, 8), 4.5, Color(1, 1, 1, 0.85 if alive else 0.15))
	# Key of memory and how many are found.
	var key := Vector2(46.0, 102.0)
	var gold := Color("#e8bd82")
	_icons.draw_arc(key, 10.0, 0.0, TAU, 24, gold, 4.0, true)
	_icons.draw_line(key + Vector2(10, 0), key + Vector2(40, 0), gold, 4.0)
	_icons.draw_line(key + Vector2(32, 0), key + Vector2(32, 10), gold, 4.0)
	_icons.draw_line(key + Vector2(40, 0), key + Vector2(40, 10), gold, 4.0)
	_icons.draw_string(_icons.get_theme_default_font(), key + Vector2(56, 8),
		"%d / %d" % [keys, key_count], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.TEXT)
