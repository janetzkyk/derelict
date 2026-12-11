class_name PropDefinition
extends Resource
## Ein Deko-Objekt aus einem Asset-Pack: Szene plus Ausrichtung und Zielgröße.
## Die Kit-Modelle haben uneinheitliche Achsen und Maßstäbe; PropFitter dreht sie mit
## `rotation_degrees` aufrecht und skaliert sie in `size` (Breite X, Höhe Y, Tiefe Z, Meter).

@export var scene: PackedScene
@export var rotation_degrees: Vector3 = Vector3.ZERO
@export var size: Vector3 = Vector3.ONE
## true: gleichmäßig skalieren (kleinster Faktor), false: auf `size` strecken.
@export var keep_aspect: bool = true
## Kollision (nur Welt-Ebene, keine Schalldämmung). Leere Größe = keine Kollision.
@export var collision_size: Vector3 = Vector3.ZERO
## Höhe der Unterkante über dem Boden (z. B. Lampen oder Lüftungen an der Wand).
@export var height: float = 0.0
## Art Direction (AP-08): Materialien beim Bauen auf die Palette umstellen (PaletteRemap).
@export var palette_remap: bool = false
## Erzwungene Grundfarbe für den Umbau (Alpha 0 = nach Materialname wählen).
@export var palette_tint: Color = Color(0, 0, 0, 0)
