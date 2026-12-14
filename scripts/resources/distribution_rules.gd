class_name DistributionRules
extends Resource
## Regeln für den ContentDistributor (P3-04): welche Items und Dokumente aufs Schiff kommen
## und wo sie liegen dürfen. Alle Werte sind Vorschläge aus docs/DERELICT_Phase3.md.

## Allgemeiner Item-Pool (jeder Eintrag = ein Fund), zufällig über alle Sektionen.
@export var items: Array[ItemData] = []
## Mindestens so viele je Deck (Item-ID -> Anzahl), zusätzlich zum Pool.
@export var min_per_deck: Dictionary = {&"battery": 1, &"medkit": 1}
## Fluchtweg-Teile (Quest-Items der Fluchtwege), weit weg vom Start und über mehrere Decks.
@export var escape_parts: Array[ItemData] = []
## Mindestabstand eines Fluchtweg-Teils zum Startraum (m entlang der Hauptachse + Deckwechsel).
@export var escape_part_min_distance: float = 20.0
## Ein Deckwechsel zählt für den Abstand so viele Meter.
@export var deck_distance: float = 20.0
## Fluchtweg-Teile auf mindestens so vielen Decks.
@export var escape_part_min_decks: int = 2
## Schlüssel-Items: Keycards je verschlossener Sektion (aus dem Generator) und diese hier
## (Brecheisen für verkeilte Türen, allgemeine Keycard für Büros); nie hinter der eigenen Tür.
@export var keycards: Array[ItemData] = []
@export var lock_items: Array[ItemData] = []
## Dokumente; mit spawn_tag landen sie in der Sektion aus `document_sections` (Tag -> Sektion).
@export var documents: Array[LoreDocument] = []
@export var document_sections: Dictionary = {&"startcode": &"bridge"}
## Startsektion (Kryo-Bucht der Medbay).
@export var start_section: StringName = &"medbay"
## Fluchtwege, die in jedem Seed lösbar sein müssen.
@export var escapes: Array[EscapeRequirement] = []
## Freie Bodenzellen je Raum als Fundorte, wenn ein Modul keine SpawnPoints hat.
@export var auto_slots_per_room: int = 4
