extends CanvasLayer
## Загадка: игрок сам пишет ответ. Панель стоит наверху экрана,
## чтобы клавиатура телефона её не закрывала.

signal answered(text: String)
signal dismissed

const UI := preload("res://scripts/ui_kit.gd")
const Story := preload("res://scripts/story.gd")
const TRIES := 3

var _root: Control
var _field: LineEdit
var _reply: Label
var _tries: Label

func _ready() -> void:
	layer = 22
	_build()
	_root.visible = false

func is_open() -> bool:
	return _root.visible

func open(wrong_answers: int) -> void:
	_field.text = ""
	_reply.text = ""
	_show_tries(wrong_answers)
	_root.visible = true
	_focus_field.call_deferred()

func close() -> void:
	_field.release_focus()
	_root.visible = false
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()

## The player wants to think and come back later; no try is spent.
func dismiss() -> void:
	if not is_open():
		return
	close()
	dismissed.emit()

func reply(text: String, wrong_answers: int) -> void:
	_reply.text = text
	_field.text = ""
	_show_tries(wrong_answers)
	_focus_field.call_deferred()

## On a computer the player can type straight away. On a phone that would
## throw the keyboard up before the riddle is read.
func _focus_field() -> void:
	if UI.on_phone() or not is_open():
		return
	_field.grab_focus()
	if _field.has_method("edit"):
		_field.call("edit")

func typed() -> String:
	return _field.text

func reply_text() -> String:
	return _reply.text

func set_answer(text: String) -> void:
	_field.text = text

func submit() -> void:
	if is_open() and not normalise(_field.text).is_empty():
		answered.emit(_field.text)

## "right", "wrong" или имя почти-верного ответа из Story.RIDDLE_ANSWERS.
static func judge(text: String) -> String:
	var answer := normalise(text)
	for verdict in Story.RIDDLE_ANSWERS:
		if Story.RIDDLE_ANSWERS[verdict].has(answer):
			return verdict
	return "wrong"

## Без регистра, знаков препинания и лишних пробелов; «ё» равно «е».
static func normalise(text: String) -> String:
	var source := text.to_lower().replace("ё", "е")
	var words: Array[String] = []
	var word := ""
	for i in range(source.length()):
		var code := source.unicode_at(i)
		if (code >= 0x430 and code <= 0x44F) or (code >= 0x61 and code <= 0x7A):
			word += source[i]
		elif not word.is_empty():
			words.append(word)
			word = ""
	if not word.is_empty():
		words.append(word)
	# «Это прощай» и «слово прощай» тоже считаются.
	while words.size() > 1 and words[0] in ["это", "слово"]:
		words.remove_at(0)
	return " ".join(PackedStringArray(words))

func _show_tries(wrong_answers: int) -> void:
	_tries.text = "Неверных ответов: %d из %d" % [wrong_answers, TRIES]

func _build() -> void:
	_root = Control.new()
	UI.full_rect(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.01, 0.025, 0.45)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.06
	panel.anchor_right = 0.94
	panel.offset_top = 12.0
	panel.add_theme_stylebox_override("panel", UI.box(Color(0.035, 0.025, 0.05, 0.96), Color("#8b7890")))
	_root.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	panel.add_child(row)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	left.add_child(UI.label(Story.NAMES["monk"], 20, UI.GOLD))
	left.add_child(UI.label(Story.RIDDLE, 22))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)

	var top := HBoxContainer.new()
	right.add_child(top)
	_tries = UI.label("", 15, UI.MUTED)
	_tries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_tries)
	var later := UI.button("Подумать ещё", Vector2(170, 42), 16)
	later.pressed.connect(dismiss)
	top.add_child(later)

	_field = LineEdit.new()
	_field.placeholder_text = "Напишите ответ" if UI.on_phone() else "Напишите ответ и нажмите Enter"
	_field.max_length = 40
	_field.custom_minimum_size = Vector2(0, 56)
	_field.add_theme_font_size_override("font_size", 24)
	_field.text_submitted.connect(func(_text: String): submit())
	right.add_child(_field)

	var send := UI.button("Ответить", Vector2(0, 56), 20)
	send.pressed.connect(submit)
	right.add_child(send)

	_reply = UI.label("", 20, UI.GOLD)
	_reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reply.custom_minimum_size = Vector2(0, 56)
	right.add_child(_reply)
