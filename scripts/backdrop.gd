extends Node2D
## Фон локации в двух состояниях: серое настоящее и цветущее воспоминание.
##
## Если в папке assets/locations/<папка локации>/ лежат картинки
## bg_1, bg_2, bg_3 и memory (png, jpg или webp), игра показывает их.
## Пока картинок нет, рисуются встроенные слои святилища.

const LAYERS := "res://assets/districts/sanctuary/"
const PAINTED := "res://assets/locations/"
const VIEW_HEIGHT := 720.0
const FADE_WIDTH := 320.0

## 0 — настоящее, 1 — воспоминание.
var memory := 0.0:
	set(value):
		memory = clampf(value, 0.0, 1.0)
		queue_redraw()

var level_width := 4800.0
var _painted: Array = []
var _painted_memory: Texture2D
var _layers := {}
var _camera_left := 0.0
var _view := Vector2(1280, 720)

func setup(folder: String, width: float) -> void:
	level_width = width
	z_index = -20
	_painted.clear()
	for i in range(3):
		var texture := _find_picture(PAINTED + folder + "/bg_%d" % (i + 1))
		if texture != null:
			_painted.append(texture)
	_painted_memory = _find_picture(PAINTED + folder + "/memory")
	for layer in ["sky", "landmark", "far", "ruins"]:
		_layers[layer] = load(LAYERS + layer + ".png")
		_layers[layer + "_memory"] = load(LAYERS + layer + "_memory.png")

func uses_painted_art() -> bool:
	return not _painted.is_empty()

func follow(camera_left: float, view: Vector2) -> void:
	_camera_left = camera_left
	_view = view
	queue_redraw()

func _find_picture(base: String) -> Texture2D:
	for extension in [".png", ".jpg", ".webp"]:
		if ResourceLoader.exists(base + extension):
			return load(base + extension)
	return null

func _draw() -> void:
	# The bottom of the picture always sits at the bottom of the screen;
	# taller screens (tablets) simply see more sky.
	var top := VIEW_HEIGHT - _view.y
	draw_rect(Rect2(_camera_left, top, _view.x, _view.y), Color("#0b0911"))
	if uses_painted_art():
		_draw_painted(top)
	else:
		_draw_layers("", 1.0, top)
		if memory > 0.0:
			_draw_layers("_memory", memory, top)

func _draw_layers(suffix: String, alpha: float, top: float) -> void:
	var tint := Color(1, 1, 1, alpha)
	var sky: Texture2D = _layers["sky" + suffix]
	draw_texture_rect(sky, Rect2(_camera_left, top, _view.x, _view.y), false, tint)
	_draw_parallax(_layers["landmark" + suffix], 0.2, 666.0, tint)
	_draw_parallax(_layers["far" + suffix], 0.12, 0.0, tint)
	_draw_parallax(_layers["ruins" + suffix], 0.65, 0.0, tint)

## factor 0 = glued to the screen, 1 = moves with the ground.
func _draw_parallax(texture: Texture2D, factor: float, x: float, tint: Color) -> void:
	draw_texture(texture, Vector2(_camera_left * (1.0 - factor) + x, 0.0), tint)

func _draw_painted(top: float) -> void:
	var count := _painted.size()
	var zone := level_width / float(count)
	var centre := _camera_left + _view.x * 0.5
	var index := clampi(int(centre / zone), 0, count - 1)
	_draw_cover(_painted[index], index, zone, 1.0 - memory, top)
	# Cross-fade into the next picture near the border between two zones.
	var border := float(index + 1) * zone
	if index + 1 < count and centre > border - FADE_WIDTH * 0.5:
		var blend := clampf((centre - border + FADE_WIDTH * 0.5) / FADE_WIDTH, 0.0, 1.0)
		_draw_cover(_painted[index + 1], index + 1, zone, blend * (1.0 - memory), top)
	border = float(index) * zone
	if index > 0 and centre < border + FADE_WIDTH * 0.5:
		var blend := clampf((border + FADE_WIDTH * 0.5 - centre) / FADE_WIDTH, 0.0, 1.0)
		_draw_cover(_painted[index - 1], index - 1, zone, blend * (1.0 - memory), top)
	if memory > 0.0:
		var picture: Texture2D = _painted_memory if _painted_memory != null else _painted[index]
		_draw_cover(picture, index, zone, memory, top)

## Fills the screen and pans slowly while the hero crosses the zone.
func _draw_cover(texture: Texture2D, index: int, zone: float, alpha: float, top: float) -> void:
	var size := texture.get_size()
	var factor := maxf(_view.x * 1.18 / size.x, _view.y / size.y)
	var drawn := size * factor
	var centre := _camera_left + _view.x * 0.5
	var progress := clampf((centre - float(index) * zone) / zone, 0.0, 1.0)
	var x := _camera_left - (drawn.x - _view.x) * progress
	var y := top + _view.y - drawn.y
	draw_texture_rect(texture, Rect2(Vector2(x, y), drawn), false, Color(1, 1, 1, alpha))
