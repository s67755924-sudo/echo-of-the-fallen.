extends CanvasLayer

signal start_requested(new_game: bool)

const TITLE_ART = preload("res://assets/title_angel.svg")
var has_save := false

func _ready() -> void:
	_build()

func _build() -> void:
	var art := TextureRect.new()
	art.texture = TITLE_ART
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(art)

	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.015, 0.035, 0.28)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var title := Label.new()
	title.text = "ECHO\nOF THE\nFALLEN"
	title.position = Vector2(430, 215)
	title.size = Vector2(260, 260)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 45)
	title.add_theme_color_override("font_color", Color("#e0d1e4"))
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "ЭХО ПАДШЕГО"
	subtitle.position = Vector2(420, 485)
	subtitle.size = Vector2(250, 34)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color("#b5a2bd"))
	add_child(subtitle)

	var menu := VBoxContainer.new()
	menu.position = Vector2(420, 650)
	menu.size = Vector2(260, 210)
	menu.add_theme_constant_override("separation", 18)
	add_child(menu)

	var start := _make_button("НАЧАТЬ ИГРУ")
	start.pressed.connect(func(): start_requested.emit(true))
	menu.add_child(start)

	var resume := _make_button("ПРОДОЛЖИТЬ")
	resume.disabled = not has_save
	resume.pressed.connect(func(): start_requested.emit(false))
	menu.add_child(resume)

	var chapter := Label.new()
	chapter.text = "ГЛАВА I  ·  ПАДЕНИЕ"
	chapter.position = Vector2(410, 930)
	chapter.size = Vector2(280, 30)
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter.add_theme_font_size_override("font_size", 13)
	chapter.add_theme_color_override("font_color", Color("#8f7d96"))
	add_child(chapter)

	var footer := Label.new()
	footer.text = "СЛУШАЙ ТИШИНУ. ОНА ПОМНИТ."
	footer.position = Vector2(60, 1195)
	footer.size = Vector2(600, 28)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color("#88768e"))
	add_child(footer)

func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(260, 58)
	button.add_theme_font_size_override("font_size", 17)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.055, 0.04, 0.07, 0.86)
	normal.border_color = Color("#a08ba5")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(2)
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.18, 0.12, 0.2, 0.96)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.035, 0.03, 0.045, 0.65)
	disabled.border_color = Color("#514655")
	button.add_theme_stylebox_override("disabled", disabled)
	return button
