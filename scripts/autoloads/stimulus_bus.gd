extends Node
## Autoload StimulusBus: zentrale Stelle für alle Reize. Schritte, Türen, Radios und
## Wurfobjekte senden hierhin; jedes Alien filtert nach seinen eigenen Sinnen.

signal stimulus_emitted(stimulus: Stimulus)

## Bezugsentfernung der Abfallkurve: wahrgenommen = Stärke / (1 + (d / ref)^2).
## ANNAHME: so abgestimmt, dass der Lauscher (Schwelle 0,021) Schleichen ab ~3 m und
## Sprinten ab ~15 m bemerkt.
const FALLOFF_REFERENCE_DISTANCE: float = 2.73
## Jede Wand zwischen Quelle und Hörer multipliziert die Stärke mit diesem Faktor.
const WALL_FACTOR: float = 0.5
const MAX_WALLS: int = 4
## Physik-Ebene 5 "SoundOcclusion".
const OCCLUSION_MASK: int = 1 << 4
## Höhe, in der Quelle und Hörer für die Wandprüfung verbunden werden.
const EAR_HEIGHT: float = 1.0
## Schrittweite beim Durchqueren einer Wand (zusammenhängende Blöcke zählen als eine Wand).
const MARCH_STEP: float = 0.1
## Anzahl der Reize, die für die Debug-Ansicht gemerkt werden.
const MAX_RECENT: int = 8

## Decks (P3-02): Jede Deckdecke zwischen Quelle und Hörer multipliziert die Stärke mit diesem
## Faktor (Vorschlag 0,35). Liegt Quelle oder Hörer in einem Treppen- oder Aufzugsschacht,
## leitet der Schacht besser (Vorschlag 0,7).
var deck_damping: float = 0.35
var shaft_damping: float = 0.7

var recent: Array[Stimulus] = []

## Lärmzonen (laute Maschinen): id -> [Rect2 in x/z, Faktor für Spielergeräusche].
var _noise_zones: Dictionary = {}
var _next_zone_id: int = 1
## Schächte zwischen Decks: id -> AABB in Weltkoordinaten.
var _shaft_zones: Dictionary = {}


## Spielergeräusche in `rect` (Welt-x/z) werden mit `factor` multipliziert (P2-05).
func register_noise_zone(rect: Rect2, factor: float) -> int:
	var id: int = _next_zone_id
	_next_zone_id += 1
	_noise_zones[id] = [rect, factor]
	return id


func unregister_noise_zone(id: int) -> void:
	_noise_zones.erase(id)


## Treppen- oder Aufzugsschacht (Welt-AABB über beide Decks): leitet Schall zwischen Decks besser.
func register_shaft_zone(box: AABB) -> int:
	var id: int = _next_zone_id
	_next_zone_id += 1
	_shaft_zones[id] = box
	return id


func unregister_shaft_zone(id: int) -> void:
	_shaft_zones.erase(id)


func is_in_shaft(pos: Vector3) -> bool:
	for id: Variant in _shaft_zones:
		if (_shaft_zones[id] as AABB).has_point(pos):
			return true
	return false


## Dämpfung durch Deckdecken zwischen rom und 	o (1,0 auf demselben Deck).
func deck_factor(from: Vector3, to: Vector3) -> float:
	var decks: int = Decks.deck_distance(from, to)
	if decks == 0:
		return 1.0
	var per_deck: float = shaft_damping if is_in_shaft(from) or is_in_shaft(to) else deck_damping
	return pow(per_deck, decks)


## Faktor der Lärmzone an `pos` (1,0 außerhalb jeder Zone).
func noise_factor_at(pos: Vector3) -> float:
	var factor: float = 1.0
	for id: Variant in _noise_zones:
		var zone: Array = _noise_zones[id] as Array
		if (zone[0] as Rect2).has_point(Vector2(pos.x, pos.z)):
			factor = minf(factor, float(zone[1]))
	return factor


func emit_stimulus(stimulus: Stimulus) -> void:
	# Reize wertet nur der Host aus (Koop später: Clients melden ihre Aktionen per RPC).
	if not Net.is_authority():
		return
	if stimulus.from_player:
		stimulus.strength *= noise_factor_at(stimulus.position)
	stimulus.time_msec = Time.get_ticks_msec()
	recent.push_front(stimulus)
	if recent.size() > MAX_RECENT:
		recent.resize(MAX_RECENT)
	stimulus_emitted.emit(stimulus)


## Kurzform für den häufigsten Fall: ein Geräusch.
func emit_sound(position: Vector3, strength: float, source: Node, from_player: bool, label: String) -> void:
	emit_stimulus(Stimulus.create(Stimulus.Type.SOUND, position, strength, source, from_player, label))


static func distance_falloff(distance: float) -> float:
	var r: float = distance / FALLOFF_REFERENCE_DISTANCE
	return 1.0 / (1.0 + r * r)


## Entfernung, ab der ein Reiz der Stärke `strength` ohne Wände unter `threshold` fällt.
static func audible_radius(strength: float, threshold: float) -> float:
	if strength <= threshold or threshold <= 0.0:
		return 0.0
	return FALLOFF_REFERENCE_DISTANCE * sqrt(strength / threshold - 1.0)


## Wahrgenommene Stärke am Hörer: Stärke x Abfall x 0,5 pro Wand x Deck-Faktor.
func perceived_strength(stimulus: Stimulus, listener_position: Vector3, world: World3D) -> Dictionary:
	var distance: float = stimulus.position.distance_to(listener_position)
	var walls: int = count_walls(world, stimulus.position, listener_position)
	var deck: float = deck_factor(stimulus.position, listener_position)
	var value: float = stimulus.strength * distance_falloff(distance) * pow(WALL_FACTOR, walls) * deck
	return {"value": value, "walls": walls, "distance": distance, "deck_factor": deck,
		"decks": Decks.deck_distance(stimulus.position, listener_position)}


## Zählt massive Wandblöcke auf der Ebene SoundOcclusion zwischen zwei Punkten.
## Sich berührende Blöcke (Teile derselben Wand) zählen als eine Wand. Gemessen wird in Ohrhöhe
## über dem Boden des Hörer-Decks (auf einem Deck wie bisher, über Decks hinweg dämpfen zusätzlich
## die Deckdecken, siehe deck_factor).
func count_walls(world: World3D, from: Vector3, to: Vector3) -> int:
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var ear: float = Decks.floor_y(Decks.index_at(to)) + EAR_HEIGHT
	var a: Vector3 = Vector3(from.x, ear, from.z)
	var b: Vector3 = Vector3(to.x, ear, to.z)
	var dir: Vector3 = (b - a).normalized()
	var walls: int = 0
	var start: Vector3 = a
	var point_query := PhysicsPointQueryParameters3D.new()
	point_query.collision_mask = OCCLUSION_MASK
	while walls < MAX_WALLS:
		var query := PhysicsRayQueryParameters3D.create(start, b, OCCLUSION_MASK)
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			break
		walls += 1
		# Durch den Block hindurchlaufen, bis wir wieder außerhalb jeder Wand sind.
		var p: Vector3 = hit["position"] as Vector3
		var remaining: float = p.distance_to(b)
		var inside: bool = true
		while inside and remaining > 0.0:
			p += dir * MARCH_STEP
			remaining -= MARCH_STEP
			point_query.position = p
			inside = not space.intersect_point(point_query, 1).is_empty()
		if remaining <= 0.0:
			break
		start = p
	return walls
