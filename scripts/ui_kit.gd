extends RefCounted
## Shared look of panels, labels and buttons.

const TEXT := Color("#e8dfea")
const MUTED := Color("#a997b0")
const GOLD := Color("#e8bd82")

static func box(background: Color, border: Color, width := 2, radius := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style

static func label(text: String, size: int, colour := TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", colour)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	node.add_theme_constant_override("shadow_offset_x", 1)
	node.add_theme_constant_override("shadow_offset_y", 2)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func button(text: String, size := Vector2(300, 64), font_size := 22) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = size
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", TEXT)
	node.add_theme_stylebox_override("normal", box(Color(0.07, 0.05, 0.1, 0.88), Color("#8f7a99")))
	var bright := box(Color(0.2, 0.14, 0.24, 0.96), GOLD)
	node.add_theme_stylebox_override("hover", bright)
	node.add_theme_stylebox_override("pressed", bright)
	node.add_theme_stylebox_override("disabled", box(Color(0.04, 0.035, 0.05, 0.6), Color("#453b4b")))
	return node

## On a phone there are on-screen buttons; on a computer, keyboard and mouse.
static func on_phone() -> bool:
	return OS.has_feature("mobile")

static func continue_hint() -> String:
	return "коснитесь экрана  ▸" if on_phone() else "пробел или щелчок мыши  ▸"

static func full_rect(node: Control) -> Control:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node
