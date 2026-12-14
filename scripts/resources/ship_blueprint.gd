class_name ShipBlueprint
extends Resource
## Bauplan des Schiffs für den ShipGenerator (P3-03): Decks, Pflicht-Sektionen, Rundwege,
## Schächte und Verbinder. Alles in Zellen (1 Zelle = 1 m).

@export var deck_count: int = 3
## Deck mit dem Startraum (Boden auf Höhe 0).
@export var start_deck: int = 1
## Pflicht-Sektionen aller Decks.
@export var sections: Array[SectionDefinition] = []
@export_group("Corridors")
## Mindestzahl an Rundwegen je Deck (Vorschlag: 2).
@export var min_loops_per_deck: int = 2
## Mindestlänge der Längsgänge (Zellen); sonst bestimmt der Platzbedarf der Sektionen die Länge.
@export var min_length: int = 50
## Abstand zwischen Raum-Modulen nebeneinander (Zellen, 1 = getrennte Wände).
@export var section_gap: int = 1
## Abstand der Gangleuchten (Zellen).
@export var corridor_light_spacing: int = 10
@export_group("Corridor modules")
## Gangnetz aus Einzelmodulen (P3-09, Variante B): gerade kurz/lang mit Tür-Slots, Ecke, T, Kreuzung.
@export var corridor_straight_short_scene: PackedScene
@export var corridor_straight_long_scene: PackedScene
@export var corridor_corner_scene: PackedScene
@export var corridor_t_scene: PackedScene
@export var corridor_cross_scene: PackedScene
@export_group("Connectors")
## Treppenhäuser je Deckpaar (an verschiedenen Enden; Vorschlag 2).
@export var stairs_per_deck_pair: int = 2
@export var stairs_lower_scene: PackedScene
@export var stairs_upper_scene: PackedScene
@export var elevator_scene: PackedScene
@export_group("Maintenance shafts")
## Mindestzahl an Sektionen je Deck, die ein Wartungsschacht verbindet.
@export var min_shaft_sections: int = 3
@export_group("Power and doors")
## Sektionen ohne Strom beim Start (Vorschlag 3–5, per Seed; Pflicht-stromlose zählen mit).
@export var unpowered_min: int = 3
@export var unpowered_max: int = 5
## Wahrscheinlichkeit, dass die Aufzüge beim Start keinen Strom haben (Vorschlag 0,25; zählt nicht zu 3–5).
@export_range(0.0, 1.0) var elevator_unpowered_chance: float = 0.25
## Verkeilte Eingangstüren je Schiff (Vorschlag 1–2, Brecheisen).
@export var wedged_min: int = 1
@export var wedged_max: int = 2
@export_group("Generation")
## Versuche mit abgeleitetem Seed, bevor der Generator aufgibt.
@export var max_attempts: int = 20
