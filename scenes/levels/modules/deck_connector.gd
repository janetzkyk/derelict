class_name DeckConnector
extends Marker3D
## Anschluss eines Moduls an ein anderes Deck (P3-02). Liegt in einem Verbinder-Modul
## (Treppenhaus, Aufzug, Leiter). Die Schiffskarte paart Anschlüsse mit gleicher `link_id`
## (kommt vom Modul) über benachbarte Decks und baut daraus Rampe, Aufzugsfahrt oder
## Leiter samt NavigationLink3D.
##
## Treppe: Der untere Anschluss liegt am Fuß der Rampe (Bodenhöhe unteres Deck), der obere
## an ihrem Ende (Bodenhöhe oberes Deck); die Rampe läuft dazwischen.
## Aufzug: ein Anschluss pro Halt in der Kabinenmitte. Leiter: unten am Leiterfuß, oben an der Luke.

enum Kind { STAIRS, ELEVATOR, LADDER }
enum End { LOWER, UPPER, STOP }

@export var kind: Kind = Kind.STAIRS
@export var end: End = End.LOWER
## Breite der Rampe (nur Treppe).
@export var width: float = 2.0


## Kennung des Verbinders (vom Modul, damit dieselbe Szene mehrfach verbaut werden kann).
func get_link_id() -> StringName:
	var module: RoomModule = get_parent() as RoomModule
	if module == null:
		return &""
	return module.link_id if module.link_id != &"" else module.module_id
