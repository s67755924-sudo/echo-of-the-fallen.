extends CanvasLayer
## Pause.

signal resume_requested
signal map_requested
signal menu_requested

const UI := preload("res://scripts/ui_kit.gd")

var _root: Control

func _ready() -> void:
	layer = 28
	_root = Control.new()
	UI.full_rect(_root)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.015, 0.01, 0.025, 0.82)
	UI.full_rect(shade)
	_root.add_child(shade)
	var column := VBoxContainer.new()
	UI.full_rect(column)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 20)
	_root.add_child(column)
	var heading := UI.label("ПАУЗА", 40)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	for entry in [["ПРОДОЛЖИТЬ", resume_requested], ["КАРТА", map_requested], ["В ГЛАВНОЕ МЕНЮ", menu_requested]]:
		var button := UI.button(entry[0], Vector2(340, 68))
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var wanted: Signal = entry[1]
		button.pressed.connect(func(): wanted.emit())
		column.add_child(button)
	var saved := "Прогресс сохраняется сам."
	if not UI.on_phone():
		saved = "A, D или стрелки — идти · Shift — бежать · пробел — прыжок · F — свет\n" \
			+ "E — действие · M — карта · F11 — во весь экран\n\n" + saved
	var note := UI.label(saved, 16, UI.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	_root.visible = false

func is_open() -> bool:
	return _root.visible

func open() -> void:
	_root.visible = true

func close() -> void:
	_root.visible = false
