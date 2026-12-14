class_name ContentDistributor
extends RefCounted
## Verteilt Items, Dokumente, Fluchtweg-Teile und Schlüssel über das generierte Schiff (P3-04).
##
## Zwei Schritte:
## 1. plan(): legt aus Generator-Ergebnis, Regeln und Seed fest, welcher Inhalt in welcher
##    Sektion liegt (ohne gebautes Level, damit Tests 1.000 Seeds prüfen können).
##    Schlüssel (Keycards, Brecheisen) landen nur in Sektionen, die ohne diesen Schlüssel
##    erreichbar sind (Ketten erlaubt), Fluchtweg-Teile weit weg vom Start auf mehreren Decks.
## 2. place(): setzt die Inhalte im gebauten Schiff auf SpawnPoints bzw. freie Bodenzellen der
##    Sektion.
## check(): simulierter Durchlauf über den Schlüssel-Graphen. Erreichbar ist eine Sektion, wenn
## sie offen ist oder ihr Schlüssel in einer erreichbaren Sektion liegt. Wartungsschächte zählen
## dabei NICHT (strenge Prüfung). Strom: Engineering-Pulte (Engineering ist nie gesperrt) oder
## Sicherung + Sicherungskasten. Treppen verbinden alle Decks, der Aufzug wird nie gebraucht.

const SALT: int = 6101
const PLACE_SALT: int = 6113
const KIND_ITEM: String = "item"
const KIND_DOCUMENT: String = "document"
const ENGINEERING: StringName = &"engineering"
const FUSE_ITEM: StringName = &"fuse"
const LOCKED_TAG: StringName = &"locked"
const ITEM_HEIGHT: float = 0.0
## Abstand freier Fundorte von Türen (Zellen).
const DOOR_CLEARANCE: int = 2

## Ergebnis von plan(): je Inhalt {kind, id, section, deck, role, res}. role: "key", "escape",
## "deck_min", "pool", "document".
class Plan:
	var entries: Array[Dictionary] = []
	var errors: Array[String] = []
	var layout_hash: int = 0


## Sektion -> {deck, center_x} aus dem Generator-Ergebnis.
static func section_info(r: ShipGenerator.Result) -> Dictionary:
	var out: Dictionary = {}
	for s: Dictionary in r.sections:
		out[s["id"]] = {"deck": int(s["deck"]), "x": (float(s["x0"]) + float(s["x1"])) * 0.5}
	return out


## Abstand einer Sektion vom Start (m): Hauptachse + Deckwechsel.
static func distance_from_start(info: Dictionary, section: StringName, rules: DistributionRules) -> float:
	var a: Dictionary = info[section] as Dictionary
	var s: Dictionary = info[rules.start_section] as Dictionary
	return absf(float(a["x"]) - float(s["x"])) + absi(int(a["deck"]) - int(s["deck"])) * rules.deck_distance


static func plan(r: ShipGenerator.Result, rules: DistributionRules, run_seed: int) -> Plan:
	var p := Plan.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, SALT])
	var info: Dictionary = section_info(r)
	var all: Array[StringName] = []
	for s: Dictionary in r.sections:
		if not all.has(s["id"] as StringName):
			all.append(s["id"] as StringName)
	# 1. Schlüssel: zufällige Reihenfolge, jeder in eine schon erreichbare Sektion (nicht die eigene).
	var keys: Array[ItemData] = []
	for item: ItemData in rules.lock_items:
		keys.append(item)
	for id: Variant in r.door_locks:
		var lock: Dictionary = r.door_locks[id] as Dictionary
		if lock["kind"] == "keycard":
			var card: ItemData = _find(rules.keycards, lock["item"] as StringName)
			if card == null:
				p.errors.append("Keycard %s fehlt in den Regeln" % lock["item"])
			elif not keys.has(card):
				keys.append(card)
	_shuffle(keys, rng)
	var key_sections: Dictionary = {}
	for key: ItemData in keys:
		var open: Array[StringName] = _accessible(all, r.door_locks, key_sections)
		var opens: Array[StringName] = _sections_opened_by(r.door_locks, key.id)
		var options: Array[StringName] = []
		for s: StringName in open:
			if not opens.has(s):
				options.append(s)
		if options.is_empty():
			p.errors.append("Kein Platz für Schlüssel %s" % key.id)
			continue
		var at: StringName = options[rng.randi_range(0, options.size() - 1)]
		key_sections[key.id] = at
		p.entries.append({"kind": KIND_ITEM, "id": key.id, "section": at, "deck": int((info[at] as Dictionary)["deck"]), "role": "key", "res": key})
	# 2. Fluchtweg-Teile: weit genug vom Start; zusammen auf mindestens escape_part_min_decks Decks.
	var far: Array[StringName] = []
	for s: StringName in all:
		if distance_from_start(info, s, rules) >= rules.escape_part_min_distance:
			far.append(s)
	var part_decks: Array[int] = []
	for i: int in rules.escape_parts.size():
		var part: ItemData = rules.escape_parts[i]
		var options: Array[StringName] = far.duplicate()
		var left: int = rules.escape_parts.size() - i
		if part_decks.size() + left <= rules.escape_part_min_decks:
			# Nur noch so viele Teile übrig wie fehlende Decks: neues Deck erzwingen.
			options = options.filter(func(s: StringName) -> bool: return not part_decks.has(int((info[s] as Dictionary)["deck"])))
		if options.is_empty():
			p.errors.append("Kein Platz für Fluchtweg-Teil %s" % part.id)
			continue
		var at: StringName = options[rng.randi_range(0, options.size() - 1)]
		var deck: int = int((info[at] as Dictionary)["deck"])
		if not part_decks.has(deck):
			part_decks.append(deck)
		p.entries.append({"kind": KIND_ITEM, "id": part.id, "section": at, "deck": deck, "role": "escape", "res": part})
	# 3. Mindestens je Deck (Batterien, Medkits).
	var by_deck: Dictionary = {}
	for s: StringName in all:
		var d: int = int((info[s] as Dictionary)["deck"])
		if not by_deck.has(d):
			by_deck[d] = []
		(by_deck[d] as Array).append(s)
	var decks: Array = by_deck.keys()
	decks.sort()
	for d: Variant in decks:
		var list: Array = by_deck[d] as Array
		for id: Variant in rules.min_per_deck:
			var item: ItemData = _find(rules.items, id as StringName)
			if item == null:
				p.errors.append("Item %s fehlt im Pool" % id)
				continue
			for n: int in int(rules.min_per_deck[id]):
				var at: StringName = list[rng.randi_range(0, list.size() - 1)] as StringName
				p.entries.append({"kind": KIND_ITEM, "id": item.id, "section": at, "deck": int(d), "role": "deck_min", "res": item})
	# 4. Restlicher Pool zufällig.
	for item: ItemData in rules.items:
		var at: StringName = all[rng.randi_range(0, all.size() - 1)]
		p.entries.append({"kind": KIND_ITEM, "id": item.id, "section": at, "deck": int((info[at] as Dictionary)["deck"]), "role": "pool", "res": item})
	# 5. Dokumente: mit Tag in die feste Sektion, sonst zufällig.
	for doc: LoreDocument in rules.documents:
		var at: StringName = all[rng.randi_range(0, all.size() - 1)]
		if doc.spawn_tag != &"" and rules.document_sections.has(doc.spawn_tag):
			at = rules.document_sections[doc.spawn_tag] as StringName
		if not info.has(at):
			p.errors.append("Sektion %s für Dokument %s fehlt" % [at, doc.id])
			continue
		p.entries.append({"kind": KIND_DOCUMENT, "id": doc.id, "section": at, "deck": int((info[at] as Dictionary)["deck"]), "role": "document", "res": doc})
	var parts: Array[String] = []
	for e: Dictionary in p.entries:
		parts.append("%s:%s@%s" % [e["kind"], e["id"], e["section"]])
	p.layout_hash = hash(";".join(parts))
	return p


## Soft-Lock-Prüfung: Fehler je Fluchtweg (leer = alle lösbar).
static func check(r: ShipGenerator.Result, rules: DistributionRules, p: Plan) -> Array[String]:
	var errors: Array[String] = []
	var all: Array[StringName] = []
	for s: Dictionary in r.sections:
		if not all.has(s["id"] as StringName):
			all.append(s["id"] as StringName)
	# Fixpunkt: Items aus erreichbaren Sektionen einsammeln, damit weitere Türen öffnen.
	var have: Dictionary = {}
	var reached: Array[StringName] = []
	var changed: bool = true
	while changed:
		changed = false
		var key_at: Dictionary = {}
		for item_id: Variant in have:
			key_at[item_id] = rules.start_section
		var acc: Array[StringName] = _accessible(all, r.door_locks, key_at)
		for s: StringName in acc:
			if reached.has(s):
				continue
			reached.append(s)
			changed = true
			for e: Dictionary in p.entries:
				if e["section"] == s and e["kind"] == KIND_ITEM:
					have[e["id"]] = int(have.get(e["id"], 0)) + 1
	# Strom-Grundregel: Strom ist ohne Aufzug erreichbar (Engineering über Treppen, nie gesperrt).
	if not reached.has(ENGINEERING):
		errors.append("Engineering nicht erreichbar (Strom)")
	for req: EscapeRequirement in rules.escapes:
		var missing: Array[String] = []
		for s: StringName in req.sections:
			if not reached.has(s):
				missing.append("Sektion %s" % s)
		for item: StringName in req.items:
			if not have.has(item):
				missing.append("Item %s" % item)
		for tag: StringName in req.document_tags:
			var found: bool = false
			for e: Dictionary in p.entries:
				if e["kind"] == KIND_DOCUMENT and (e["res"] as LoreDocument).spawn_tag == tag and reached.has(e["section"] as StringName):
					found = true
			if not found:
				missing.append("Dokument %s" % tag)
		for s: StringName in req.powered_sections:
			var powered: bool = not r.unpowered.has(s) or reached.has(ENGINEERING) or (have.has(FUSE_ITEM) and reached.has(s))
			if not powered:
				missing.append("Strom %s" % s)
		if not missing.is_empty():
			errors.append("%s: %s" % [req.id, ", ".join(missing)])
	return errors


## Setzt die geplanten Inhalte ins gebaute Schiff. Liefert die erzeugten Pickups.
static func place(level: GeneratedShipLevel, p: Plan, rules: DistributionRules, run_seed: int) -> Array[Node3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, PLACE_SALT])
	var out: Array[Node3D] = []
	var used: Dictionary = {}
	var inner_locked: Array[String] = _inner_locked_rooms(level)
	var counter: int = 0
	for e: Dictionary in p.entries:
		var section: StringName = e["section"] as StringName
		var important: bool = e["role"] in ["key", "escape"] or e["kind"] == KIND_DOCUMENT
		var slot: Dictionary = _slot(level, section, e, important, inner_locked, used, rng, rules)
		if slot.is_empty():
			push_warning("Kein Fundort für %s in %s" % [e["id"], section])
			continue
		var deck: DeckLevel = slot["deck"] as DeckLevel
		var node: Node3D
		if e["kind"] == KIND_ITEM:
			var pickup: ItemPickup = GrayboxLevel.PICKUP_SCENE.instantiate() as ItemPickup
			pickup.item = e["res"] as ItemData
			pickup.interactable_id = StringName("item_%s_%d" % [e["id"], counter])
			node = pickup
		else:
			var doc: DocumentPickup = deck.document_scene.instantiate() as DocumentPickup
			doc.document = e["res"] as LoreDocument
			doc.interactable_id = StringName("doc_%s" % e["id"])
			node = doc
		counter += 1
		node.set_meta(&"content_section", section)
		node.set_meta(&"content_role", e["role"])
		deck.add_child(node)
		node.global_position = slot["pos"] as Vector3
		out.append(node)
	return out


## Fundort in der Sektion: zuerst passende SpawnPoints der Module, sonst freie Bodenzellen.
static func _slot(level: GeneratedShipLevel, section: StringName, e: Dictionary, important: bool,
		inner_locked: Array[String], used: Dictionary, rng: RandomNumberGenerator, rules: DistributionRules) -> Dictionary:
	var want_kind: SpawnPoint.Kind = SpawnPoint.Kind.DOCUMENT if e["kind"] == KIND_DOCUMENT else SpawnPoint.Kind.ITEM
	var tag: StringName = (e["res"] as LoreDocument).spawn_tag if e["kind"] == KIND_DOCUMENT else &""
	var points: Array[Dictionary] = []
	var tagged: Array[Dictionary] = []
	for d: DeckLevel in level.decks:
		for m: RoomModule in d.get_modules():
			if m.section != section:
				continue
			for sp: SpawnPoint in m.get_spawn_points():
				var key: String = "sp:%d" % sp.get_instance_id()
				if used.has(key) or sp.kind != want_kind:
					continue
				if important and sp.tag == LOCKED_TAG:
					continue
				var entry: Dictionary = {"deck": d, "pos": Vector3(sp.global_position.x, d.global_position.y + ITEM_HEIGHT, sp.global_position.z), "key": key}
				if tag != &"" and sp.tag == tag:
					tagged.append(entry)
				elif sp.tag == &"" or sp.tag == LOCKED_TAG:
					points.append(entry)
	if important:
		points = _prefer_safe(level, points)
	var pick: Dictionary = {}
	if not tagged.is_empty():
		pick = tagged[0]
	elif not points.is_empty():
		pick = points[rng.randi_range(0, points.size() - 1)]
	else:
		var cells: Array[Dictionary] = _free_cells(level, section, important, inner_locked, used, rules)
		if important:
			cells = _prefer_safe(level, cells)
		if not cells.is_empty():
			pick = cells[rng.randi_range(0, cells.size() - 1)]
	if not pick.is_empty():
		used[pick["key"]] = true
	return pick


## Freie Bodenzellen der Sektion (kein Dekor, Abstand zu Türen), höchstens auto_slots_per_room je Raum.
static func _free_cells(level: GeneratedShipLevel, section: StringName, important: bool, inner_locked: Array[String],
		used: Dictionary, rules: DistributionRules) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: DeckLevel in level.decks:
		var keys: Array[String] = d.get_room_keys()
		keys.sort()
		for room: String in keys:
			if d.section_of(room) != section or (important and inner_locked.has(room)):
				continue
			var r: Rect2i = d.layout.rooms[room] as Rect2i
			var found: Array[Dictionary] = []
			for y: int in range(r.position.y + 1, r.end.y - 1, 2):
				for x: int in range(r.position.x + 1, r.end.x - 1, 2):
					var c := Vector2i(x, y)
					var key: String = "cell:%d:%d:%d" % [d.deck_index, x, y]
					if used.has(key) or d.layout.get_cell(c) != ModuleFactory.FLOOR or d.decor_cells.has(c) or _near_door(d, c):
						continue
					found.append({"deck": d, "pos": d.to_global(d.cell_to_world(c)) + Vector3.UP * ITEM_HEIGHT, "key": key})
			# Gleichmäßig über den Raum: jede n-te Zelle.
			var step: int = maxi(1, found.size() / maxi(1, rules.auto_slots_per_room))
			for i: int in range(0, found.size(), step):
				out.append(found[i])
	return out


## Wichtiges (Schlüssel, Fluchtweg-Teile, Dokumente) liegt möglichst nicht in Gefahrenzonen (P3-06).
## Hat die Sektion keinen sicheren Platz (Reaktor aus einem Raum), bleibt es bei allen Plätzen.
static func _prefer_safe(level: Node, spots: Array[Dictionary]) -> Array[Dictionary]:
	var safe: Array[Dictionary] = spots.filter(func(s: Dictionary) -> bool: return not _in_hazard(level, s["pos"] as Vector3))
	return safe if not safe.is_empty() else spots


static func _in_hazard(level: Node, pos: Vector3) -> bool:
	for node: Node in level.get_tree().get_nodes_in_group(HazardZone.GROUP):
		if (node as HazardZone).contains(pos):
			return true
	return false


static func _near_door(d: DeckLevel, c: Vector2i) -> bool:
	for y: int in range(-DOOR_CLEARANCE, DOOR_CLEARANCE + 1):
		for x: int in range(-DOOR_CLEARANCE, DOOR_CLEARANCE + 1):
			var ch: String = d.layout.get_cell(c + Vector2i(x, y))
			if ch == "D" or ch == "K" or ch == ModuleFactory.VENT:
				return true
	return false


## Räume hinter Innentüren mit eigener Keycard (Büro), nicht die ganzen gesperrten Sektionen.
static func _inner_locked_rooms(level: GeneratedShipLevel) -> Array[String]:
	var out: Array[String] = []
	var section_locked: Array[StringName] = []
	for id: Variant in level.generation.door_locks:
		section_locked.append(id as StringName)
	for room: String in level.get_locked_rooms():
		if not section_locked.has(level.section_of(room)):
			out.append(room)
	return out


## Sektionen, die mit den bisher platzierten Schlüsseln (Item-ID -> Sektion) erreichbar sind.
static func _accessible(all: Array[StringName], locks: Dictionary, key_sections: Dictionary) -> Array[StringName]:
	var acc: Array[StringName] = []
	for s: StringName in all:
		if not locks.has(s):
			acc.append(s)
	var changed: bool = true
	while changed:
		changed = false
		for s: StringName in all:
			if acc.has(s):
				continue
			var item: StringName = (locks[s] as Dictionary)["item"] as StringName
			if key_sections.has(item) and acc.has(key_sections[item] as StringName):
				acc.append(s)
				changed = true
	return acc


static func _sections_opened_by(locks: Dictionary, item: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for s: Variant in locks:
		if (locks[s] as Dictionary)["item"] == item:
			out.append(s as StringName)
	return out


static func _find(list: Array[ItemData], id: StringName) -> ItemData:
	for item: ItemData in list:
		if item.id == id:
			return item
	return null


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp
