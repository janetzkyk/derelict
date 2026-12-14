class_name SectionDefinition
extends Resource
## Eine Schiffssektion für den ShipGenerator (P3-03): Deck, Lage auf der Hauptachse, Varianten.
## Fehlen Varianten-Szenen, baut der Generator Platzhalter-Räume in `placeholder_sizes`
## (# ASSET: echte Varianten kommen mit P3-09 bis P3-11).

enum Position { ANY, FRONT, REAR }

@export var id: StringName = &""
## Raumschlüssel (Übersetzung) der Platzhalter-Räume.
@export var room_key: String = ""
## Deck (0 = oben).
@export var deck: int = 0
## Lage entlang der Hauptachse: vorn (Bug), hinten (Heck) oder frei.
@export var position: Position = Position.ANY
## Varianten als Raum-Module (RoomModule-Szenen).
@export var variants: Array[PackedScene] = []
## Größen (Zellen inkl. Wände) der Platzhalter-Varianten, die fehlende Szenen ersetzen.
@export var placeholder_sizes: Array[Vector2i] = []
## Anzahl Varianten insgesamt (Szenen + Platzhalter).
@export var variant_count: int = 3
## Strom beim Start (P3-05 verfeinert das per Seed).
@export var powered_at_start: bool = true
## P3-05: Darf der Seed die Sektion beim Start stromlos machen? (Start und Engineering nicht.)
@export var can_lose_power: bool = true
## P3-05: Keycard der Sektion (z. B. &"keycard_bridge"). Leer = keine Keycard-Tür.
@export var keycard_item: StringName = &""
## P3-05: Wahrscheinlichkeit, dass die Eingangstür mit der Keycard verschlossen ist.
@export_range(0.0, 1.0) var keycard_chance: float = 1.0
## P3-05: Darf der Seed die Eingangstür verkeilen (Brecheisen)?
@export var can_be_wedged: bool = true
## Startraum des Spielers liegt in dieser Sektion (Platzhalter bekommen Kryo-Bucht und Startpunkt).
@export var is_start: bool = false
## Raumschlüssel des Startraums in Platzhaltern.
@export var start_room_key: String = "ROOM_CRYO"
## P3-08: zusätzliche Verstecke dieser Sektion (je Eintrag eines, an freien Wänden).
@export var hiding_spots: Array[HidingSpotData] = []
