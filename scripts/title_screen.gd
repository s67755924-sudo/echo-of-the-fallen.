extends CanvasLayer
## Main menu, drawn over the living world.

signal start_requested(new_game: bool)

const UI := preload("res://scripts/ui_kit.gd")

var has_save := false

var _root: Control
var _menu: VBoxContainer
var _confirm: VBoxContainer
var _resume: Button

func _ready() -> void:
	layer = 25
	_root = Control.new()
	UI.full_rect(_root)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.05, 0.45)
	UI.full_rect(shade)
	_root.add_child(shade)

	var column := VBoxContainer.new()
	column.anchor_left = 1.0
	column.anchor_right = 1.0
	column.anchor_bottom = 1.0
	column.offset_left = -540.0
	column.offset_right = -90.0
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	_root.add_child(column)
	for part in [["ECHO OF THE FALLEN", 40, UI.TEXT], ["Эхо падшего", 26, UI.GOLD]]:
		var caption := UI.label(part[0], part[1], part[2])
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(caption)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 40)
	column.add_child(gap)

	_menu = _group(column)
	_resume = _entry(_menu, "ПРОДОЛЖИТЬ", func(): start_requested.emit(false))
	_entry(_menu, "НОВАЯ ИГРА", _ask_new_game)
	_entry(_menu, "ВЫЙТИ", func(): get_tree().quit())

	_confirm = _group(column)
	var warning := UI.label("Сохранённое прохождение будет стёрто.", 19)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_child(warning)
	_entry(_confirm, "ДА, НАЧАТЬ ЗАНОВО", func(): start_requested.emit(true))
	_entry(_confirm, "НАЗАД", func(): _show_menu())
	_show_menu()

func _group(parent: Control) -> VBoxContainer:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 16)
	parent.add_child(group)
	return group

func _entry(parent: Control, caption: String, action: Callable) -> Button:
	var button := UI.button(caption, Vector2(330, 66))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func is_open() -> bool:
	return _root.visible

func open(saved: bool) -> void:
	has_save = saved
	_root.visible = true
	_show_menu()

func close() -> void:
	_root.visible = false

func _show_menu() -> void:
	_menu.visible = true
	_confirm.visible = false
	_resume.visible = has_save

func _ask_new_game() -> void:
	if not has_save:
		start_requested.emit(true)
		return
	_menu.visible = false
	_confirm.visible = true
