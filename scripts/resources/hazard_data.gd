class_name HazardData
extends Resource
## Umweltgefahr einer HazardZone (P3-06): Art, Schaden pro Sekunde, Schutz.

## &"radiation" (Reaktorkern), &"heat" (Engineering), &"vacuum" (EVA außen).
@export var kind: StringName = &"radiation"
@export var damage_per_second: float = 5.0
## Item-IDs, die schützen, solange sie getragen werden (leer = kein Schutz, nur meiden).
@export var protection_items: Array[StringName] = []
## Geigerzähler-Klicken als Hörhinweis (Bus SFX).
@export var geiger: bool = false
## Klicks pro Sekunde am Rand bzw. in der Mitte der Zone.
@export var geiger_rate_min: float = 2.0
@export var geiger_rate_max: float = 12.0
## Farbe der Debug-Anzeige (F3).
@export var debug_color: Color = Color(0.3, 1.0, 0.3, 0.25)
