extends RefCounted
## ГОРОД: локации, главы и кварталы.
## Распределение по главам и кварталам ещё не решено: -1 и "" значат «не назначено».

## Сколько ключей открывают путь к Смерти.
const KEY_COUNT := 7

const CHAPTERS := ["Тьма", "Тень", "Свет"]
const QUARTERS := {"left": "Левый квартал", "right": "Правый квартал"}

## У каждой локации три фона и один фон воспоминания.
const BACKGROUNDS_PER_LOCATION := 3

## map — точка на картинке карты (assets/map/city_map.webp).
const LIST := [
	{"id": "sanctuary", "folder": "01_sanctuary", "name": "Разрушенное святилище",
		"chapter": -1, "quarter": "", "map": Vector2(216, 406), "open": true},
	{"id": "catacombs", "folder": "02_catacombs", "name": "Подземные катакомбы",
		"chapter": -1, "quarter": "", "map": Vector2(353, 652), "open": false},
	{"id": "street", "folder": "03_timeless_street", "name": "Безвременная улица",
		"chapter": -1, "quarter": "", "map": Vector2(565, 434), "open": false},
	{"id": "cathedral", "folder": "04_eclipse_cathedral", "name": "Собор Затмения",
		"chapter": -1, "quarter": "", "map": Vector2(768, 608), "open": false},
	{"id": "garden", "folder": "05_garden_of_souls", "name": "Сад потерянных душ",
		"chapter": -1, "quarter": "", "map": Vector2(1145, 463), "open": false},
	{"id": "labyrinth", "folder": "06_mirror_labyrinth", "name": "Зеркальный лабиринт",
		"chapter": -1, "quarter": "", "map": Vector2(1210, 727), "open": false},
	{"id": "loisa", "folder": "07_loisa_house", "name": "Дом Лоизы",
		"chapter": -1, "quarter": "", "map": Vector2(1516, 617), "open": false},
	{"id": "castle", "folder": "08_death_castle", "name": "Замок Смерти",
		"chapter": -1, "quarter": "", "map": Vector2(1421, 150), "open": false},
]

static func find(id: String) -> Dictionary:
	for place in LIST:
		if place["id"] == id:
			return place
	return {}

static func chapter_title(place: Dictionary) -> String:
	var number: int = place["chapter"]
	if number < 0:
		return ""
	var roman: Array = ["I", "II", "III"]
	return "Глава %s · %s" % [roman[number], CHAPTERS[number]]

## Название локации, а перед ним глава, если она уже назначена.
static func heading(place: Dictionary, separator: String) -> String:
	var title := String(place["name"])
	var chapter: String = chapter_title(place)
	if chapter.is_empty():
		return title
	return chapter + separator + title
