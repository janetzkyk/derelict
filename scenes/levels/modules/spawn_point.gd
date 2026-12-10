class_name SpawnPoint
extends Marker3D
## Möglicher Fundort in einem Raum-Modul. Die Slice-Karte verteilt Items und Dokumente
## mit der Seed-RNG auf diese Punkte (P2-03).

enum Kind { ITEM, DOCUMENT }

@export var kind: Kind = Kind.ITEM
## Optional: nur Inhalte mit passendem Tag landen hier (z. B. &"startcode" im Büro).
@export var tag: StringName = &""
