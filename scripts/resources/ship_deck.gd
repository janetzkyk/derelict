class_name ShipDeck
extends Resource
## Ein Deck des Schiffs (P3-02): Kennung, Lage (Index 0 = oberstes Deck), Bodenhöhe und die
## Sektionen, die auf diesem Deck liegen (Deck-Aufteilung F1).

@export var id: StringName = &""
## 0 = oberstes Deck. Deck 1 der Spezifikation (oben) hat Index 0.
@export var index: int = 0
## Bodenhöhe in Weltkoordinaten (m). Die Schiffskarte setzt sie aus `deck_spacing`.
@export var height: float = 0.0
## Übersetzungsschlüssel für den Decknamen (Schiffsplan, Debug).
@export var display_name: String = ""
@export var sections: Array[StringName] = []
