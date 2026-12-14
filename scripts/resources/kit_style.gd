class_name KitStyle
extends Resource
## Sektions-Variante des Baukastens (Art Direction 2.3): nur Teil- und Materialtausch.
## Wandteile werden je Wandlauf seed-fest nach Gewicht gewählt.

@export var wall_parts: Array[StringName] = [&"wall_panel"]
## Gewicht je Wandteil (gleiche Reihenfolge; fehlt ein Wert, zählt 1).
@export var wall_weights: PackedFloat32Array = PackedFloat32Array()
## Bodenplatte (leer = Bodenmaterial des Themes bleibt).
@export var floor_part: StringName = &""
@export var floor_edge_part: StringName = &"floor_edge"
## Grundfarbe für PaletteRemap (Alpha 0 = Farben des Kits auf die Palette umstellen).
@export var tint: Color = Color(0, 0, 0, 0)
## Wie weit die Wandverkleidung vor der Wandfläche liegt (Meter, Vorderkante).
@export var protrusion: float = 0.25
## Rohrleitungen oben an den Wänden.
@export var pipes: bool = false
## Kabelkanal an der Wandkrone.
@export var cable_duct: bool = false
## Decals je Raum (Namen aus dem Decal-Atlas, zufällig gewählt).
@export var decals: PackedStringArray = PackedStringArray()


func pick_wall(rng: RandomNumberGenerator) -> StringName:
	if wall_parts.is_empty():
		return &""
	var total: float = 0.0
	for i: int in wall_parts.size():
		total += _weight(i)
	var r: float = rng.randf() * total
	for i: int in wall_parts.size():
		r -= _weight(i)
		if r <= 0.0:
			return wall_parts[i]
	return wall_parts[wall_parts.size() - 1]


func _weight(i: int) -> float:
	return wall_weights[i] if i < wall_weights.size() else 1.0