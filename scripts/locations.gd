extends RefCounted
## ГОРОД: локации, главы и кварталы.
## Чтобы переставить локацию в другую главу или квартал, правьте только этот файл.

const CHAPTERS := ["Тьма", "Тень", "Свет"]
const QUARTERS := {"left": "Левый квартал", "right": "Правый квартал"}

## У каждой локации три фона и один фон воспоминания.
const BACKGROUNDS_PER_LOCATION := 3

## map — точка на картинке карты (assets/map/city_map.webp).
const LIST := [
	{"id": "sanctuary", "folder": "01_sanctuary", "name": "Разрушенное святилище",
		"chapter": 0, "quarter": "left", "map": Vector2(216, 406), "open": true},
	{"id": "catacombs", "folder": "02_catacombs", "name": "Подземные катакомбы",
		"chapter": 0, "quarter": "left", "map": Vector2(353, 652), "open": false},
	{"id": "street", "folder": "03_timeless_street", "name": "Безвременная улица",
		"chapter": 0, "quarter": "left", "map": Vector2(565, 434), "open": false},
	{"id": "cathedral", "folder": "04_eclipse_cathedral", "name": "Собор Затмения",
		"chapter": 1, "quarter": "left", "map": Vector2(768, 608), "open": false},
	{"id": "garden", "folder": "05_garden_of_souls", "name": "Сад потерянных душ",
		"chapter": 1, "quarter": "right", "map": Vector2(1145, 463), "open": false},
	{"id": "labyrinth", "folder": "06_mirror_labyrinth", "name": "Зеркальный лабиринт",
		"chapter": 1, "quarter": "right", "map": Vector2(1210, 727), "open": false},
	{"id": "loisa", "folder": "07_loisa_house", "name": "Дом Лоизы",
		"chapter": 2, "quarter": "right", "map": Vector2(1516, 617), "open": false},
	{"id": "castle", "folder": "08_death_castle", "name": "Замок Смерти",
		"chapter": 2, "quarter": "right", "map": Vector2(1421, 150), "open": false},
]

## Ключ даёт каждая локация, кроме самого замка.
const KEY_COUNT := 7

static func find(id: String) -> Dictionary:
	for place in LIST:
		if place["id"] == id:
			return place
	return {}

static func chapter_title(place: Dictionary) -> String:
	var number: int = place["chapter"]
	var roman: Array = ["I", "II", "III"]
	return "Глава %s · %s" % [roman[number], CHAPTERS[number]]
