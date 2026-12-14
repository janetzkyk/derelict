class_name KitPart
extends Resource
## Ein Teil des Raum-Baukastens (P3-01, Art Direction 2.3). Entweder eine Kit-Szene
## (Quaternius MegaKit, CC0) oder ein eigenes Mesh (tools/kit_build.gd). Maße beziehen sich
## auf die Ursprungsgröße; der KitBuilder streckt Wandteile auf Wandlänge und Wandhöhe.

enum Category { WALL, CORNER_INNER, CORNER_OUTER, WALL_END, BULKHEAD_FRAME, BULKHEAD_LEAF,
	FLOOR, FLOOR_EDGE, PIPE, CABLE_DUCT, LAMP, EMERGENCY_LIGHT, TERMINAL_NICHE, FLOOR_VENT }

@export var id: StringName
@export var category: Category = Category.WALL
## Kit-Szene (hat Vorrang) oder eigenes Mesh.
@export var scene: PackedScene
@export var mesh: Mesh
## Länge entlang der Wand bzw. Kantenlänge einer Bodenplatte (Meter, Ursprungsgröße).
@export var native_length: float = 4.0
## Höhe in der Ursprungsgröße (Wandteile werden auf die Wandhöhe gestreckt).
@export var native_height: float = 3.0
## Höhe auf die Wandhöhe strecken (Wände, Ecken); sonst unverändert (Rohre, Lampen).
@export var stretch_height: bool = true
## Quelle und Lizenz (für LICENSES.md und den Art-Check).
@export var source: String = ""