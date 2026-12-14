class_name ShipDeckPlan
extends Resource
## Bauplan eines Decks für die Schiffskarte (P3-02): welche Module, wo sie liegen und wie sie
## andocken. Der ShipGenerator (P3-03) erzeugt solche Pläne aus dem Seed; die Test-Schiffe
## liegen als .tres vor. Format von places/docks/closures wie bei SliceLayout.

## 0 = oberstes Deck.
@export var index: int = 0
## Modul-ID -> Szene (RoomModule). Eine Szene darf mehrfach vorkommen (eigene IDs).
@export var modules: Dictionary = {}
## Modul-ID -> Kennung des Deck-Verbinders (Treppenhaus/Aufzug/Leiter über mehrere Decks).
@export var link_ids: Dictionary = {}
## Modul-ID -> Schiffssektion (überschreibt die Sektion aus der Modul-Szene).
@export var sections: Dictionary = {}
## Modul-ID -> Räume umbenennen: {alter Schlüssel: neuer Schlüssel} (Raumschlüssel sind schiffsweit eindeutig).
@export var room_renames: Dictionary = {}
## "modul:drehungen:x:z" (feste Lage in Zellen, gleiche Weltkoordinaten auf allen Decks).
@export var places: PackedStringArray = PackedStringArray()
## "modul:andockpunkt > zielmodul:zielandockpunkt"
@export var docks: PackedStringArray = PackedStringArray()
## "a:x = b:y" (Rundwege)
@export var closures: PackedStringArray = PackedStringArray()
## P3-05: Sektion -> Sperre der Eingangstür: {"kind": "keycard"|"wedged", "item": StringName}.
@export var door_locks: Dictionary = {}

## Im Code gebaute Module (ModuleFactory: Korridore des Generators, Test-Schiff). Ihre
## module_id ist zugleich die Modul-ID in places/docks; link_ids/sections/room_renames gelten auch für sie.
var built_modules: Array[RoomModule] = []
