class_name Decks
extends RefCounted
## Deck-Wissen für alle Systeme (P3-02): Auf welchem Deck liegt ein Punkt, wie viele Decks
## liegen zwischen zwei Punkten? Die Schiffskarte meldet ihre Decks per `configure()`;
## alle anderen Karten (Graubox, Slice) haben genau ein Deck, dann ist alles Deck 0 und
## kein System verhält sich anders als bisher.

## Ein Punkt gilt erst ab dieser Höhe über einem Deckboden als auf dem höheren Deck
## (auf halber Treppe bleibt man noch unten, kurz vor dem Ende gilt man als oben).
const DECK_SWITCH_HEIGHT: float = 1.5

## Bodenhöhe je Deck (Welt-y), Reihenfolge = Deck-Index (0 = oberstes Deck).
static var floor_heights: PackedFloat32Array = PackedFloat32Array()


## Die Schiffskarte meldet die Bodenhöhen ihrer Decks (Index 0 = oben). Leer = ein Deck.
static func configure(heights: PackedFloat32Array) -> void:
	floor_heights = heights.duplicate()


static func reset() -> void:
	floor_heights = PackedFloat32Array()


static func count() -> int:
	return maxi(1, floor_heights.size())


static func is_multi_deck() -> bool:
	return floor_heights.size() > 1


## Index des Decks, auf dem `pos` liegt (0 = oberstes). Ohne Decks immer 0.
static func index_at(pos: Vector3) -> int:
	if floor_heights.size() <= 1:
		return 0
	var best: int = floor_heights.size() - 1
	var best_floor: float = -INF
	for i: int in floor_heights.size():
		var h: float = floor_heights[i]
		# Höchster Boden, über dem der Punkt (abzüglich Umschalthöhe) liegt.
		if pos.y + DECK_SWITCH_HEIGHT * 0.5 >= h and h > best_floor:
			best_floor = h
			best = i
	return best


## Bodenhöhe des Decks `index` (ohne Decks 0).
static func floor_y(index: int) -> float:
	if index < 0 or index >= floor_heights.size():
		return 0.0
	return floor_heights[index]


## Anzahl der Deckdecken zwischen zwei Punkten.
static func deck_distance(a: Vector3, b: Vector3) -> int:
	return absi(index_at(a) - index_at(b))


static func same_deck(a: Vector3, b: Vector3) -> bool:
	return index_at(a) == index_at(b)
