class_name LevelLayout
extends Resource
## Handgebautes Level als Textkarte (1 Zeichen = 1 Zelle). Daten statt Code:
## das Layout liegt als .tres in resources/levels/ und lässt sich ohne Skriptänderung tauschen.
##
## Legende: '#' Wand, ' ' leer, '.' Boden, 'D' Tür (2 Zellen), 'v' Wartungsschacht,
## 'L' Spind, 'c' Kiste, 'E' Notlicht, 'f' flackerndes Notlicht,
## 'P' Spielerstart, 'A' Alienstart, 'b' Flasche zum Aufheben, 'T' Sicht-Testobjekt,
## 'K' Tür mit Keycard (2 Zellen), 'M' Maschinenblock (hoch, blockiert Weg, nicht Schall),
## 'S' Rampe eines Treppenhauses (kein Boden, P3-02), 'o' Deckenöffnung über einer Rampe (kein Boden).

@export var display_name: String = ""
@export var rows: PackedStringArray = PackedStringArray()
## Raumname (Übersetzungsschlüssel) -> Innenrechteck in Zellen.
@export var rooms: Dictionary = {}
## Rechteck, in dem der Wartungsschacht liegt.
@export var shaft_rect: Rect2i = Rect2i()
## Zelle in der Mitte des Schachts (für Tests und Debug).
@export var shaft_center_cell: Vector2i = Vector2i.ZERO
## Raumschlüssel -> Schiffssektion (für PowerGrid). Räume ohne Eintrag gehören zu keiner Sektion.
@export var room_sections: Dictionary = {}
## Raumschlüssel -> Faktor für Spielergeräusche (laute Maschinen: 0,5).
@export var room_noise_factors: Dictionary = {}
@export var cell_size: float = 1.0
@export var wall_height: float = 2.6


func get_width() -> int:
	return rows[0].length() if not rows.is_empty() else 0


func get_height() -> int:
	return rows.size()


func get_cell(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= get_height() or cell.x < 0 or cell.x >= get_width():
		return " "
	return rows[cell.y][cell.x]
