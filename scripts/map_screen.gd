extends CanvasLayer
## The map of the city. Tap a location to read about it.

signal closed

const UI := preload("res://scripts/ui_kit.gd")
const Locations := preload("res://scripts/locations.gd")
const PICTURE := preload("res://assets/map/city_map.webp")

var current := "sanctuary"
var found_keys: Array = []

var _root: Control
var _overlay: Control
var _info: Label
var _time := 0.0

func _ready() -> void:
	layer = 30
	_root = Control.new()
	UI.full_rect(_root)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color("#0b0911")
	UI.full_rect(shade)
	_root.add_child(shade)
	var picture := TextureRect.new()
	picture.texture = PICTURE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(picture)
	_root.add_child(picture)
	_overlay = Control.new()
	UI.full_rect(_overlay)
	_overlay.draw.connect(_draw_markers)
	_overlay.gui_input.connect(_on_tap)
	_root.add_child(_overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.2
	panel.anchor_right = 0.8
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -104.0
	panel.offset_bottom = -18.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.box(Color(0.035, 0.025, 0.05, 0.94), Color("#8b7890")))
	_root.add_child(panel)
	_info = UI.label("", 19)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_info)

	var close_button := UI.button("ЗАКРЫТЬ", Vector2(170, 62), 19)
	close_button.anchor_left = 1.0
	close_button.anchor_right = 1.0
	close_button.anchor_top = 1.0
	close_button.anchor_bottom = 1.0
	close_button.offset_left = -196.0
	close_button.offset_right = -26.0
	close_button.offset_top = -86.0
	close_button.offset_bottom = -24.0
	close_button.pressed.connect(close)
	_root.add_child(close_button)
	_root.visible = false

func is_open() -> bool:
	return _root.visible

func open(current_id: String, keys: Array) -> void:
	current = current_id
	found_keys = keys
	_root.visible = true
	select(current_id)

func close() -> void:
	if not _root.visible:
		return
	_root.visible = false
	closed.emit()

func select(id: String) -> void:
	var place: Dictionary = Locations.find(id)
	if place.is_empty():
		return
	var state := "пока закрыто — локация ещё строится"
	if found_keys.has(id):
		state = "ключ памяти найден"
	elif place["open"]:
		state = "вы здесь, ключ ещё не найден"
	var details: Array = []
	var chapter: String = Locations.chapter_title(place)
	if not chapter.is_empty():
		details.append(chapter)
	var quarter: String = Locations.QUARTERS.get(place["quarter"], "")
	if not quarter.is_empty():
		details.append(quarter)
	details.append(state)
	_info.text = "%s\n%s" % [place["name"], "  ·  ".join(details)]

func info_text() -> String:
	return _info.text

func _process(delta: float) -> void:
	if _root.visible:
		_time += delta
		_overlay.queue_redraw()

## Where a point of the picture is on the screen.
func _on_screen(point: Vector2) -> Vector2:
	var view := _overlay.size
	var size := PICTURE.get_size()
	var factor := minf(view.x / size.x, view.y / size.y)
	return (view - size * factor) * 0.5 + point * factor

func _on_tap(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for place in Locations.LIST:
			var at: Vector2 = place["map"]
			if event.position.distance_to(_on_screen(at)) < 70.0:
				select(place["id"])
				return

func _draw_markers() -> void:
	for place in Locations.LIST:
		var point: Vector2 = place["map"]
		var at := _on_screen(point)
		var gold := Color("#ffd99a")
		if found_keys.has(place["id"]):
			_overlay.draw_circle(at, 19.0, Color(0.1, 0.07, 0.12, 0.92))
			_overlay.draw_arc(at + Vector2(-5, 0), 6.0, 0.0, TAU, 20, gold, 3.0, true)
			_overlay.draw_line(at + Vector2(1, 0), at + Vector2(12, 0), gold, 3.0)
			_overlay.draw_line(at + Vector2(11, 0), at + Vector2(11, 7), gold, 3.0)
		elif not place["open"]:
			_overlay.draw_circle(at, 15.0, Color(0.08, 0.06, 0.1, 0.9))
			_overlay.draw_arc(at + Vector2(0, -3), 5.0, PI, TAU, 16, Color("#c9a0a0"), 2.5, true)
			_overlay.draw_rect(Rect2(at + Vector2(-7, -3), Vector2(14, 11)), Color("#c9a0a0"))
		if place["id"] == current:
			var pulse := 26.0 + sin(_time * 3.0) * 5.0
			_overlay.draw_arc(at, pulse, 0.0, TAU, 48, gold, 3.5, true)
			_overlay.draw_string(_overlay.get_theme_default_font(), at + Vector2(-42, 50),
				"ВЫ ЗДЕСЬ", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, gold)
