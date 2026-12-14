extends Node
## Automatische Prüfungen Phase 3a (Schiff). Aufruf:
##   godot --headless --fixed-fps 60 --path . -- --test=p3a
## Läuft auf dem Test-Schiff (--map=ship_test, drei Decks). Main setzt `main` vor dem Einhängen.

## Erwarteter Aufbau des Test-Schiffs.
const DECK_COUNT: int = 3
const STAIRS_COUNT: int = 2
const LADDER_COUNT: int = 1
const LIFT_STOPS: int = 3
const START_ROOM: String = "ROOM_CRYO"
## Verschlossene Räume (eigene Schlösser, nicht Teil der Deck-Prüfung).
const LOCKED_ROOMS: PackedStringArray = ["ROOM_OFFICE"]
## Navigationsebenen: Spieler-Agent (Gehen + Aufzug), Kletterer (Gehen + Leiter).
const NAV_PLAYER: int = ShipLevel.NAV_LAYER_WALK | ShipLevel.NAV_LAYER_ELEVATOR
const NAV_CLIMBER: int = ShipLevel.NAV_LAYER_WALK | ShipLevel.NAV_LAYER_LADDER
const PATH_END_TOLERANCE: float = 0.5
## Verbinder-Pfad: höchstens so viel länger als die Luftlinie (sonst läuft er außen herum).
const SHORTCUT_FACTOR: float = 2.0
## Alien läuft über die Treppe: Zeitlimit und Ankunftsabstand.
const WALK_LIMIT_SECONDS: float = 45.0
const WALK_ARRIVE_DISTANCE: float = 1.5
const ALIEN_TEST_SPEED: float = 3.0
## Spieler auf der Rampe: Laufzeit je Richtung.
const RAMP_WALK_SECONDS: float = 6.0
const HEIGHT_TOLERANCE: float = 0.3
## Schall: Abstand Quelle -> Hörer, gleiche x/z auf zwei Decks.
const SOUND_STRENGTH: float = 1.0
const FACTOR_EPSILON: float = 0.001
## Generator (P3-03): Blueprint, Seeds für den Dauerlauf (--seeds=N überschreibt), feste Seeds.
const BLUEPRINT_PATH: String = "res://resources/ship/ship_blueprint.tres"
const RULES_PATH: String = "res://resources/ship/distribution_rules.tres"
const SEED_COUNT: int = 1000
const SEED_BASE: int = 100000
const DETERMINISM_SEEDS: Array[int] = [1111, 2222, 987654]
## Ladezeit des generierten Schiffs (Vorschlag < 10 s auf dem Entwicklungsrechner).
const LOAD_LIMIT_SECONDS: float = 10.0
## Feste Achse: Sektion -> erwartetes Deck.
const AXIS_DECKS: Dictionary = {&"bridge": 0, &"medbay": 1, &"engineering": 1, &"reactor_core": 1, &"hangar": 2}
## P3-05: Lärmwerte der Türen (Vorschläge der Spezifikation) und Toleranz.
const PRY_NOISE: float = 0.6
const SEAL_NOISE: float = 0.7
const NOISE_EPSILON: float = 0.01
const REBAKE_LIMIT_SECONDS: float = 10.0
const ITEM_DIR: String = "res://resources/items/%s.tres"
const KEYCARD_ITEMS: Array[StringName] = [&"keycard_bridge", &"keycard_hangar", &"keycard_lab", &"keycard_reactor"]
var main: Main
var player: Player
var alien: Alien
var ship: ShipLevel
var results: Array[String] = []
var failures: int = 0
var _only: Array[String] = []


func _ready() -> void:
	player = main.player
	alien = main.alien
	ship = main.level as ShipLevel
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot.call_deferred(arg.get_slice("=", 1))
			return
	_run.call_deferred()


## Screenshot der Schiffskarte (mit Grafik starten): --map=ship|ship_test --shot=bild.png [--deck=N]
## setzt den Spieler auf Deck N (1 = oben) in den ersten Gang und speichert das Bild.
func _shot(path: String) -> void:
	alien.ai_enabled = false
	park_alien()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--room=") and ship != null:
			for key: String in ship.get_room_keys():
				if key.begins_with(arg.get_slice("=", 1)):
					place_player(ship.room_walk_point(key))
					break
		if arg.begins_with("--deck=") and ship != null:
			var index: int = int(arg.get_slice("=", 1)) - 1
			for key: String in ship.get_room_keys():
				if key.begins_with("ROOM_CORRIDOR_D%d" % (index + 1)):
					place_player(ship.room_walk_point(key))
					break
	if OS.get_cmdline_user_args().has("--lit"):
		# Nur für Kontrollbilder: hartes Oberlicht, damit Geometrie und Material sichtbar sind.
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-70.0, 30.0, 0.0)
		sun.light_energy = 1.2
		main.add_child(sun)
		main.vision.suspend(true)
	if OS.get_cmdline_user_args().has("--open-map"):
		# P3-12: Schiffsplan am Terminal des Startdecks geöffnet zeigen.
		var terminal: Interactable = Interactable.find_by_id(get_tree(), &"ship_map_d2")
		if terminal != null:
			for key: String in ["ROOM_CRYO", "ROOM_CORRIDOR_D2_NORTH", "ROOM_CORRIDOR_D2_CROSS1"]:
				RunState.mark_room_visited(key)
			place_player(terminal.global_position + terminal.global_basis.z, -terminal.global_basis.z)
			await frames(0.3)
			player.request_interact(terminal.interactable_id)
	main.camera_rig.snap_to_target()
	await frames(2.0)
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(path)
	print("Screenshot %s: %s" % [path, error_string(err)])
	get_tree().quit()


func _run() -> void:
	await frames(0.5)
	alien.ai_enabled = false
	if ship == null:
		check("P3a Schiffskarte geladen", false, "Level ist %s" % main.level.get_class())
		_finish()
		return
	if TestCatalog.current_suite() == "ship":
		await _run_ship()
		return
	_only = TestCatalog.selected_functions("p3a")
	if _want("_test_generator_determinism"):
		await _test_generator_determinism()
	if _want("_test_generator_seeds"):
		await _test_generator_seeds()
	if _want("_test_distribution_seeds"):
		await _test_distribution_seeds()
	if _want("_test_deck_layout"):
		await _test_deck_layout()
	if _want("_test_deck_reachability"):
		await _test_deck_reachability()
	if _want("_test_alien_stairs"):
		await _test_alien_stairs()
	if _want("_test_player_connectors"):
		await _test_player_connectors()
	if _want("_test_deck_sound"):
		await _test_deck_sound()
	if _want("_test_door_types"):
		await _test_door_types()
	if _want("_test_power_v2"):
		await _test_power_v2()
	if _want("_test_life_support_seal"):
		await _test_life_support_seal()
	if _want("_test_health_hazards"):
		await _test_health_hazards()
	if _want("_test_body_feedback"):
		await _test_body_feedback()
	if _want("_test_hiding_kinds"):
		await _test_hiding_kinds()
	if _want("_test_module_variants"):
		await _test_module_variants()
	if _want("_test_sections_p311"):
		await _test_sections_p311()
	_finish()


func _finish() -> void:
	print("\n==== %s: %d checks, %d failed ====" % [TestCatalog.current_suite().to_upper(), results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)


func check(name: String, ok: bool, detail: String = "") -> void:
	var line: String = "%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail]
	results.append(line)
	print(line)
	if not ok:
		failures += 1


func _want(fn: String) -> bool:
	return _only.is_empty() or _only.has(fn)


func frames(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		await get_tree().physics_frame


func place_player(pos: Vector3, look: Vector3 = Vector3.FORWARD) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.look_direction = look.normalized()
	player.aim_locked = true


func park_alien() -> void:
	alien.stop_moving()
	alien.velocity = Vector3.ZERO
	alien.global_position = ship.room_walk_point("ROOM_ENGINEERING")


func _map() -> RID:
	return alien.get_world_3d().navigation_map


func _path(from: Vector3, to: Vector3, layers: int) -> PackedVector3Array:
	var map: RID = _map()
	return NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, from),
		NavigationServer3D.map_get_closest_point(map, to), true, layers)


static func _length(path: PackedVector3Array) -> float:
	var total: float = 0.0
	for i: int in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


# --- P3-02 Aufbau ------------------------------------------------------------------

func _test_deck_layout() -> void:
	check("P3-02 Drei Decks gebaut", ship.decks.size() == DECK_COUNT and Decks.count() == DECK_COUNT,
		"%d Decks" % ship.decks.size())
	var heights_ok: bool = true
	for d: DeckLevel in ship.decks:
		var want: float = ship.deck_floor_y(d.deck_index)
		heights_ok = heights_ok and is_equal_approx(d.global_position.y, want) and is_equal_approx(Decks.floor_y(d.deck_index), want)
	check("P3-02 Deckhöhen (Abstand %.1f m, Mitte auf 0)" % ship.deck_spacing, heights_ok)
	check("P3-02 Verbinder: 2 Treppen, 1 Leiter, Aufzug über 3 Decks",
		ship.stairs.size() == STAIRS_COUNT and ship.ladders.size() == LADDER_COUNT
		and ship.elevators.size() == 1 and ship.elevators[0].stops.size() == LIFT_STOPS,
		"Treppen %d, Leitern %d, Aufzüge %d" % [ship.stairs.size(), ship.ladders.size(), ship.elevators.size()])
	var keys: Array[String] = ship.get_room_keys()
	var unique: Dictionary = {}
	for k: String in keys:
		unique[k] = true
	check("P3-02 Raumschlüssel schiffsweit eindeutig", unique.size() == keys.size(), "%d Räume" % keys.size())
	check("P3-02 Start im Kryoraum auf dem mittleren Deck",
		ship.room_at(ship.player_spawn) == START_ROOM and Decks.index_at(ship.player_spawn) == ship.reference_deck,
		"%s, Deck %d" % [ship.room_at(ship.player_spawn), Decks.index_at(ship.player_spawn)])
	# Gleiche Weltkoordinaten: Treppenfuß und -ende liegen in x genau übereinander.
	var aligned: bool = true
	for s: Dictionary in ship.stairs:
		var foot: Vector3 = s["foot"] as Vector3
		var top: Vector3 = s["top"] as Vector3
		aligned = aligned and is_equal_approx(foot.x, top.x) and int(s["upper_deck"]) == int(s["lower_deck"]) - 1
	check("P3-02 Treppenhäuser übereinander (gleiche x/z auf allen Decks)", aligned)


# --- P3-02 Erreichbarkeit ----------------------------------------------------------

func _test_deck_reachability() -> void:
	var missing_player: Array[String] = []
	var missing_walk: Array[String] = []
	for key: String in ship.get_room_keys():
		if LOCKED_ROOMS.has(key):
			continue
		var goal: Vector3 = ship.room_walk_point(key)
		var path: PackedVector3Array = _path(ship.player_spawn, goal, NAV_PLAYER)
		if path.is_empty() or path[path.size() - 1].distance_to(goal) > PATH_END_TOLERANCE + 0.5:
			missing_player.append(key)
		var walk: PackedVector3Array = _path(ship.player_spawn, goal, ShipLevel.NAV_LAYER_WALK)
		if walk.is_empty() or walk[walk.size() - 1].distance_to(goal) > PATH_END_TOLERANCE + 0.5:
			missing_walk.append(key)
	check("P3-02 Jeder Raum auf jedem Deck erreichbar (Treppen + Aufzug)", missing_player.is_empty(), str(missing_player))
	check("P3-02 Jeder Raum auch nur über Treppen erreichbar (Alien ohne Aufzug)", missing_walk.is_empty(), str(missing_walk))
	# Aufzug: Deck 3 -> Deck 1 ist mit Aufzug kurz, ohne nicht.
	var lift_low: Vector3 = ship.room_walk_point("ROOM_LIFT_LIFT_D3")
	var lift_top: Vector3 = ship.room_walk_point("ROOM_LIFT_LIFT_D1")
	var direct: float = lift_low.distance_to(lift_top)
	var with_lift: float = _length(_path(lift_low, lift_top, NAV_PLAYER))
	var without: float = _length(_path(lift_low, lift_top, ShipLevel.NAV_LAYER_WALK))
	check("P3-02 Aufzug verbindet die Decks (nur Spieler-Ebene)", with_lift < direct * SHORTCUT_FACTOR and without > with_lift * SHORTCUT_FACTOR,
		"mit %.1f m, ohne %.1f m" % [with_lift, without])
	# Leiter: nur für Kletterer.
	var ladder_low: Vector3 = ship.room_walk_point("ROOM_LADDER_LADDER_A_D2")
	var ladder_top: Vector3 = ship.room_walk_point("ROOM_LADDER_LADDER_A_D1")
	var climb: float = _length(_path(ladder_low, ladder_top, NAV_CLIMBER))
	var walk_around: float = _length(_path(ladder_low, ladder_top, ShipLevel.NAV_LAYER_WALK))
	check("P3-02 Leiter nur für Kletterer im Navmesh", climb < ship.deck_spacing * SHORTCUT_FACTOR and walk_around > climb * SHORTCUT_FACTOR,
		"Kletterer %.1f m, Gehen %.1f m" % [climb, walk_around])


# --- P3-02 Alien über die Treppe ---------------------------------------------------

## Das Alien läuft physisch (NavigationAgent3D + Rampe) zu einem Raum auf einem anderen Deck.
func _walk_alien_to(key: String) -> Dictionary:
	var goal: Vector3 = ship.room_walk_point(key)
	alien.stuck_give_ups = 0
	alien.move_to(goal, ALIEN_TEST_SPEED)
	var t: float = 0.0
	while t < WALK_LIMIT_SECONDS:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if alien.global_position.distance_to(goal) < WALK_ARRIVE_DISTANCE:
			break
	alien.stop_moving()
	return {"arrived": alien.global_position.distance_to(goal) < WALK_ARRIVE_DISTANCE,
		"deck": Decks.index_at(alien.global_position), "want": Decks.index_at(goal), "time": t,
		"pos": alien.global_position.snapped(Vector3.ONE * 0.1)}


func _test_alien_stairs() -> void:
	place_player(ship.room_walk_point("ROOM_POD_DECK"))
	player.is_dead = false
	alien.global_position = ship.room_walk_point("ROOM_CORRIDOR_D2")
	alien.velocity = Vector3.ZERO
	await frames(0.2)
	for key: String in ["ROOM_CORRIDOR_D1", "ROOM_CORRIDOR_D3", "ROOM_CORRIDOR_D2"]:
		var r: Dictionary = await _walk_alien_to(key)
		check("P3-02 Alien läuft über die Treppe nach %s" % key, bool(r["arrived"]) and int(r["deck"]) == int(r["want"]),
			"%.1f s, Deck %d, bei %s, Aufgaben %d" % [float(r["time"]), int(r["deck"]), r["pos"], alien.stuck_give_ups])
	park_alien()


# --- P3-02 Spieler: Rampe, Aufzug, Leiter, Deck-Sicht ------------------------------

func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await frames(seconds)
	Input.action_release(action)
	await frames(0.3)


func _deck_view_ok(index: int) -> bool:
	if ship.current_deck != index:
		return false
	for d: DeckLevel in ship.decks:
		if d.visible != (d.deck_index >= index):
			return false
		if (d.deck_index == index) != ship.is_deck_lit(d.deck_index) and ship.dim_lower_decks:
			return false
	return true


func _view_detail() -> String:
	var parts: Array[String] = []
	for d: DeckLevel in ship.decks:
		parts.append("D%d %s%s" % [d.deck_index + 1, "sichtbar" if d.visible else "aus", " hell" if ship.is_deck_lit(d.deck_index) else ""])
	return "aktuell %d: %s" % [ship.current_deck, ", ".join(parts)]


func _test_player_connectors() -> void:
	park_alien()
	player.input_enabled = true
	# Rampe hinauf: Treppe A (unteres Ende auf dem mittleren Deck).
	var stair: Dictionary = ship.stairs[0]
	for s: Dictionary in ship.stairs:
		if int(s["lower_deck"]) == ship.reference_deck:
			stair = s
	var foot: Vector3 = stair["foot"] as Vector3
	var top: Vector3 = stair["top"] as Vector3
	var dir: Vector3 = Vector3(top.x - foot.x, 0.0, top.z - foot.z).normalized()
	var up_action: StringName = &"move_back" if dir.z > 0.5 else &"move_forward"
	var down_action: StringName = &"move_forward" if dir.z > 0.5 else &"move_back"
	place_player(foot + Vector3.UP * 0.1, dir)
	await frames(0.3)
	check("P3-02 Deck-Sicht am Start (nur oberes Deck aus, unteres dunkel)", _deck_view_ok(ship.reference_deck), _view_detail())
	await _hold(up_action, RAMP_WALK_SECONDS)
	var up_deck: int = int(stair["upper_deck"])
	check("P3-02 Spieler läuft die Rampe hinauf", absf(player.global_position.y - ship.deck_floor_y(up_deck)) < HEIGHT_TOLERANCE,
		"bei %s" % player.global_position.snapped(Vector3.ONE * 0.1))
	check("P3-02 Deck-Sicht oben (alle Decks sichtbar, nur das eigene hell)", _deck_view_ok(up_deck), _view_detail())
	await _hold(down_action, RAMP_WALK_SECONDS)
	check("P3-02 Spieler läuft die Rampe hinunter", absf(player.global_position.y - ship.deck_floor_y(ship.reference_deck)) < HEIGHT_TOLERANCE,
		"bei %s" % player.global_position.snapped(Vector3.ONE * 0.1))
	check("P3-02 Deck-Sicht zurück", _deck_view_ok(ship.reference_deck), _view_detail())

	# Aufzug: mittleres Deck -> unterstes Deck.
	var lift: Elevator = ship.elevators[0]
	var from: int = lift.stop_index(ship.reference_deck)
	var stop_pos: Vector3 = lift.stops[from]["position"] as Vector3
	place_player(stop_pos + Vector3.UP * 0.05)
	await frames(0.2)
	var noises: Array[Stimulus] = []
	var listen: Callable = func(s: Stimulus) -> void: noises.append(s)
	StimulusBus.stimulus_emitted.connect(listen)
	var target_deck: int = ship.reference_deck + 1
	check("P3-02 Aufzug fahrbereit mit Strom", lift.can_ride(ship.reference_deck, 1))
	await lift.ride(player, ship.reference_deck, 1)
	await frames(0.3)
	StimulusBus.stimulus_emitted.disconnect(listen)
	check("P3-02 Aufzug bringt den Spieler ein Deck tiefer", Decks.index_at(player.global_position) == target_deck
		and absf(player.global_position.y - ship.deck_floor_y(target_deck)) < HEIGHT_TOLERANCE,
		"bei %s" % player.global_position.snapped(Vector3.ONE * 0.1))
	check("P3-02 Aufzug macht Lärm", not noises.is_empty() and noises[0].strength >= lift.ride_noise - FACTOR_EPSILON, "%d Reize" % noises.size())
	check("P3-02 Deck-Sicht nach Aufzugfahrt (obere Decks aus)", _deck_view_ok(target_deck), _view_detail())
	PowerGrid.set_powered(lift.stops[lift.stop_index(target_deck)]["section"] as StringName, false)
	check("P3-02 Aufzug ohne Strom fährt nicht", not lift.can_ride(target_deck, -1))
	PowerGrid.set_powered(lift.stops[lift.stop_index(target_deck)]["section"] as StringName, true)

	# Leiter: mittleres Deck -> oberes Deck.
	var ladder: Ladder = ship.ladders[0]
	place_player(ladder.lower_position + Vector3.UP * 0.05)
	await frames(0.3)
	await ladder.climb(player, true)
	await frames(0.3)
	check("P3-02 Leiter hinauf", Decks.index_at(player.global_position) == ladder.upper_deck
		and absf(player.global_position.y - ship.deck_floor_y(ladder.upper_deck)) < HEIGHT_TOLERANCE,
		"bei %s" % player.global_position.snapped(Vector3.ONE * 0.1))
	await ladder.climb(player, false)
	await frames(0.3)
	check("P3-02 Leiter hinunter", Decks.index_at(player.global_position) == ladder.lower_deck,
		"bei %s" % player.global_position.snapped(Vector3.ONE * 0.1))
	check("P3-02 Spieler nach Verbindern wieder steuerbar", not player.is_traversing and not player.get_node(^"CollisionShape3D").get(&"disabled"))
	player.input_enabled = true


# --- P3-02 Schall über Decks -------------------------------------------------------

func _test_deck_sound() -> void:
	# Sprint auf dem mittleren Deck, Hörer genau darüber (oberes Deck, Mittelgang).
	var listener: Vector3 = ship.room_walk_point("ROOM_CORRIDOR_D1")
	var source: Vector3 = Vector3(listener.x, ship.deck_floor_y(ship.reference_deck), listener.z)
	var same: Vector3 = Vector3(listener.x, ship.deck_floor_y(0), listener.z + 0.01)
	var s := Stimulus.create(Stimulus.Type.SOUND, source, SOUND_STRENGTH, null, true, "step_sprint")
	var world: World3D = alien.get_world_3d()
	var across: Dictionary = StimulusBus.perceived_strength(s, listener, world)
	check("P3-02 Sprint ein Deck tiefer gedämpft (Deckfaktor %.2f)" % StimulusBus.deck_damping,
		absf(float(across["deck_factor"]) - StimulusBus.deck_damping) < FACTOR_EPSILON and int(across["decks"]) == 1,
		"Faktor %.2f, Decks %d" % [float(across["deck_factor"]), int(across["decks"])])
	var two := Stimulus.create(Stimulus.Type.SOUND, Vector3(listener.x, ship.deck_floor_y(2), listener.z), SOUND_STRENGTH, null, true, "step_sprint")
	var far: Dictionary = StimulusBus.perceived_strength(two, listener, world)
	check("P3-02 Zwei Decks: Dämpfung doppelt", absf(float(far["deck_factor"]) - pow(StimulusBus.deck_damping, 2.0)) < FACTOR_EPSILON,
		"Faktor %.3f" % float(far["deck_factor"]))
	var near := Stimulus.create(Stimulus.Type.SOUND, same, SOUND_STRENGTH, null, true, "step_sprint")
	check("P3-02 Selbes Deck ungedämpft", is_equal_approx(float(StimulusBus.perceived_strength(near, listener, world)["deck_factor"]), 1.0))
	# Im Treppenhaus trägt der Schall besser.
	var stair: Dictionary = ship.stairs[0]
	var foot: Vector3 = stair["foot"] as Vector3
	var top: Vector3 = stair["top"] as Vector3
	var shaft_sound := Stimulus.create(Stimulus.Type.SOUND, foot, SOUND_STRENGTH, null, true, "step_sprint")
	var shaft: Dictionary = StimulusBus.perceived_strength(shaft_sound, top, world)
	check("P3-02 Treppenhaus leitet Schall (Faktor %.2f)" % StimulusBus.shaft_damping,
		absf(float(shaft["deck_factor"]) - StimulusBus.shaft_damping) < FACTOR_EPSILON, "Faktor %.2f" % float(shaft["deck_factor"]))
	# Das Alien trägt den Deckfaktor für die Debug-Ansicht ein.
	alien.ai_enabled = true
	alien.global_position = listener
	alien.velocity = Vector3.ZERO
	await frames(0.2)
	var heard := Stimulus.create(Stimulus.Type.SOUND, source, SOUND_STRENGTH, player, true, "step_sprint")
	StimulusBus.emit_stimulus(heard)
	await frames(0.1)
	alien.ai_enabled = false
	check("P3-02 Debug-Ansicht kennt den Deckfaktor", absf(heard.debug_deck_factor - StimulusBus.deck_damping) < FACTOR_EPSILON,
		"%.2f" % heard.debug_deck_factor)
	park_alien()


# --- P3-03 Generator (ohne Bauen) ----------------------------------------------------

func _blueprint() -> ShipBlueprint:
	return load(BLUEPRINT_PATH) as ShipBlueprint


static func _seed_count() -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			return int(arg.get_slice("=", 1))
	return SEED_COUNT


func _test_generator_determinism() -> void:
	var generator := ShipGenerator.new(_blueprint())
	var same: bool = true
	var hashes: Dictionary = {}
	for s: int in DETERMINISM_SEEDS:
		var a: ShipGenerator.Result = generator.generate(s)
		var b: ShipGenerator.Result = generator.generate(s)
		same = same and a.is_valid() and a.layout_hash == b.layout_hash
		hashes[a.layout_hash] = true
		ShipGenerator.free_result(a)
		ShipGenerator.free_result(b)
	check("P3-03 Gleicher Seed -> identisches Schiff (Hash über Module, Lage, Drehung)", same)
	check("P3-03 Verschiedene Seeds -> verschiedene Schiffe", hashes.size() == DETERMINISM_SEEDS.size(), "%d Varianten" % hashes.size())
	await get_tree().process_frame


func _test_generator_seeds() -> void:
	var generator := ShipGenerator.new(_blueprint())
	var count: int = _seed_count()
	var invalid: Array[String] = []
	var retries: int = 0
	var axis_errors: Array[String] = []
	var min_loops: int = 1 << 20
	var min_shaft: int = 1 << 20
	var reasons: Dictionary = {}
	var power_errors: Array[String] = []
	var power_counts: Dictionary = {}
	var lock_counts: Dictionary = {}
	var start: int = Time.get_ticks_msec()
	for i: int in count:
		var s: int = SEED_BASE + i
		var r: ShipGenerator.Result = generator.generate(s)
		if not r.is_valid():
			if invalid.size() < 5:
				invalid.append("%d: %s" % [s, "; ".join(r.errors.slice(0, 2))])
			else:
				invalid.append(str(s))
		else:
			retries += r.attempts - 1
			for e: String in r.rejected:
				var k: String = e.get_slice(" bei ", 0).get_slice("(", 0)
				reasons[k] = int(reasons.get(k, 0)) + 1
			for d: Variant in r.loops:
				min_loops = mini(min_loops, int(r.loops[d]))
			for d: Variant in r.shaft_sections:
				min_shaft = mini(min_shaft, int(r.shaft_sections[d]))
			var perr: String = _power_error(r, _blueprint(), power_counts, lock_counts)
			if perr != "" and power_errors.size() < 5:
				power_errors.append("%d: %s" % [s, perr])
			var err: String = _axis_error(r)
			if err != "" and axis_errors.size() < 5:
				axis_errors.append("%d: %s" % [s, err])
		ShipGenerator.free_result(r)
		if i % 50 == 49:
			await get_tree().process_frame
	var seconds: float = (Time.get_ticks_msec() - start) / 1000.0
	if not reasons.is_empty():
		print("  Verworfene Versuche: %s" % reasons)
	check("P3-03 %d Seeds ohne ungültiges Schiff" % count, invalid.is_empty(),
		"%d ungültig %s, %d Wiederholungen, %.1f s" % [invalid.size(), str(invalid.slice(0, 5)), retries, seconds])
	check("P3-03 Mindestens %d Rundwege je Deck" % _blueprint().min_loops_per_deck, min_loops >= _blueprint().min_loops_per_deck, "kleinster Wert %d" % min_loops)
	check("P3-03 Schächte verbinden mindestens %d Sektionen je Deck" % _blueprint().min_shaft_sections, min_shaft >= _blueprint().min_shaft_sections, "kleinster Wert %d" % min_shaft)
	check("P3-03 Feste Hauptachse (Brücke vorn, Medbay vorn, Engineering/Reaktor hinten, Hangar unten)", axis_errors.is_empty(), str(axis_errors))
	check("P3-05 %d Seeds: 3–5 Sektionen stromlos, Start/Engineering mit Strom, Sperren gültig" % count, power_errors.is_empty(),
		"%s stromlos je Anzahl %s, Sperren %s" % [str(power_errors), str(power_counts), str(lock_counts)])


## P3-05: Strom und Sperren eines Ergebnisses prüfen; zählt die Verteilung mit.
static func _power_error(r: ShipGenerator.Result, bp: ShipBlueprint, power_counts: Dictionary, lock_counts: Dictionary) -> String:
	var n: int = 0
	for id: StringName in r.unpowered:
		if id in [&"medbay", &"engineering"]:
			return "%s stromlos" % id
		if id != ShipGenerator.ELEVATOR_SECTION:
			n += 1
	power_counts[n] = int(power_counts.get(n, 0)) + 1
	if n < bp.unpowered_min or n > bp.unpowered_max:
		return "%d stromlos" % n
	var wedged: int = 0
	for id: Variant in r.door_locks:
		var kind: String = (r.door_locks[id] as Dictionary)["kind"]
		lock_counts[kind] = int(lock_counts.get(kind, 0)) + 1
		if kind == "wedged":
			wedged += 1
			if id in [&"medbay", &"engineering"]:
				return "%s verkeilt" % id
	if wedged < bp.wedged_min or wedged > bp.wedged_max:
		return "%d verkeilt" % wedged
	return ""

## Prüft Deck und Lage der Achsen-Sektionen: vorn = kleinstes x0 der Reihe, hinten = größtes x1 der Reihe.
static func _axis_error(r: ShipGenerator.Result) -> String:
	for s: Dictionary in r.sections:
		var id: StringName = s["id"] as StringName
		if AXIS_DECKS.has(id) and int(AXIS_DECKS[id]) != int(s["deck"]):
			return "%s auf Deck %d" % [id, int(s["deck"]) + 1]
		for o: Dictionary in r.sections:
			if int(o["deck"]) != int(s["deck"]) or bool(o["north"]) != bool(s["north"]) or o["id"] == id:
				continue
			if id in [&"bridge", &"medbay"] and int(o["x0"]) < int(s["x0"]):
				return "%s nicht vorn (%s davor)" % [id, o["id"]]
			if id in [&"engineering", &"reactor_core"] and not (o["id"] in [&"engineering", &"reactor_core"]) and int(o["x1"]) > int(s["x1"]):
				return "%s nicht hinten (%s dahinter)" % [id, o["id"]]
	return ""


# --- P3-03 Generiertes Schiff (Suite ship, --map=ship) --------------------------------

func _run_ship() -> void:
	var load_seconds: float = Time.get_ticks_msec() / 1000.0
	var gen: GeneratedShipLevel = ship as GeneratedShipLevel
	check("P3-03 Generiertes Schiff geladen (Seed %d)" % RunState.run_seed, gen != null and gen.generation != null and gen.generation.is_valid(),
		"Versuche %d" % (gen.generation.attempts if gen != null and gen.generation != null else 0))
	if gen == null:
		_finish()
		return
	if OS.get_cmdline_user_args().has("--pod-bot"):
		await _wait_rebake()
		await _run_pod_bot(gen)
		_finish()
		return
	check("P3-03 Ladezeit unter %.0f s" % LOAD_LIMIT_SECONDS, load_seconds < LOAD_LIMIT_SECONDS, "%.1f s bis Testbeginn" % load_seconds)
	check("P3-03 Drei Decks, Treppenhäuser an beiden Enden, Aufzug über alle Decks",
		ship.decks.size() == DECK_COUNT and ship.stairs.size() == (DECK_COUNT - 1) * gen.blueprint.stairs_per_deck_pair
		and ship.elevators.size() == 1 and ship.elevators[0].stops.size() == DECK_COUNT,
		"Decks %d, Treppen %d, Aufzug-Halte %d" % [ship.decks.size(), ship.stairs.size(), ship.elevators[0].stops.size() if not ship.elevators.is_empty() else 0])
	check("P3-03 Start im Kryoraum auf dem mittleren Deck", ship.room_at(ship.player_spawn) == START_ROOM and Decks.index_at(ship.player_spawn) == gen.blueprint.start_deck,
		"%s, Deck %d" % [ship.room_at(ship.player_spawn), Decks.index_at(ship.player_spawn) + 1])
	var missing: Array[String] = []
	var missing_walk: Array[String] = []
	var locked: Array[String] = ship.get_locked_rooms()
	for key: String in ship.get_room_keys():
		if LOCKED_ROOMS.has(key) or locked.has(key):
			continue
		var goal: Vector3 = ship.room_walk_point(key)
		var path: PackedVector3Array = _path(ship.player_spawn, goal, NAV_PLAYER)
		if path.is_empty() or path[path.size() - 1].distance_to(goal) > PATH_END_TOLERANCE + 0.5:
			missing.append(key)
		var walk: PackedVector3Array = _path(ship.player_spawn, goal, ShipLevel.NAV_LAYER_WALK)
		if walk.is_empty() or walk[walk.size() - 1].distance_to(goal) > PATH_END_TOLERANCE + 0.5:
			missing_walk.append(key)
	check("P3-03 Jede Sektion erreichbar (Navmesh je Deck + Verbinder)", missing.is_empty(), str(missing))
	check("P3-03 Jede Sektion für Aliens über Treppen erreichbar", missing_walk.is_empty(), str(missing_walk))
	# Schacht: begehbar für den Spieler, kein Navmesh für das Alien.
	var shaft_cells: int = 0
	var nav_in_shaft: int = 0
	for d: DeckLevel in ship.decks:
		for c: Vector2i in d.shaft_cells:
			shaft_cells += 1
			var p: Vector3 = d.to_global(d.cell_to_world(c))
			var nearest: Vector3 = NavigationServer3D.map_get_closest_point(_map(), p)
			if Vector2(nearest.x - p.x, nearest.z - p.z).length() < 0.2 and absf(nearest.y - p.y) < 0.5:
				nav_in_shaft += 1
	check("P3-03 Wartungsschächte ohne Alien-Navmesh", shaft_cells > 0 and nav_in_shaft == 0, "%d Schachtzellen, %d mit Navmesh" % [shaft_cells, nav_in_shaft])
	await _wait_rebake()
	await _ship_content(gen)
	await _ship_power_and_locks(gen)
	await _ship_map_terminals(gen)
	if OS.get_cmdline_user_args().has("--bench-variants"):
		await _bench_variants(gen)
	_finish()


## Erreicht ein Pfad vom Startpunkt den Raum?
func _reaches(from: Vector3, key: String, layers: int) -> bool:
	var goal: Vector3 = ship.room_walk_point(key)
	var path: PackedVector3Array = _path(from, goal, layers)
	return not path.is_empty() and path[path.size() - 1].distance_to(goal) <= PATH_END_TOLERANCE + 0.5


func _wait_rebake() -> void:
	await frames(0.1)
	var t: float = 0.0
	while ship.is_nav_rebaking() and t < REBAKE_LIMIT_SECONDS:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await frames(0.1)


# --- P3-05 Generiertes Schiff: Strom und Sperren ------------------------------------

func _ship_power_and_locks(gen: GeneratedShipLevel) -> void:
	var r: ShipGenerator.Result = gen.generation
	var counted: int = 0
	for id: StringName in r.unpowered:
		if id != ShipGenerator.ELEVATOR_SECTION:
			counted += 1
	var bp: ShipBlueprint = gen.blueprint
	var power_ok: bool = counted >= bp.unpowered_min and counted <= bp.unpowered_max and PowerGrid.is_powered(&"medbay") and PowerGrid.is_powered(&"engineering")
	for id: StringName in r.unpowered:
		power_ok = power_ok and not PowerGrid.is_powered(id)
	check("P3-05 Strom per Seed: %d–%d Sektionen stromlos, Start und Engineering mit Strom" % [bp.unpowered_min, bp.unpowered_max], power_ok,
		"stromlos %s" % str(r.unpowered))
	# Geräte: Sicherungskasten je Sektion, Verteilerpult je stromloser Sektion, Life-Support-Pult.
	var boxes: Array[StringName] = []
	var consoles: Array[StringName] = []
	var ls: LifeSupportConsole = null
	for node: Node in get_tree().get_nodes_in_group(&"interactables"):
		if node is SectionFuseBox:
			boxes.append((node as SectionFuseBox).section)
		elif node is PowerConsole:
			consoles.append((node as PowerConsole).target_section)
		elif node is LifeSupportConsole:
			ls = node as LifeSupportConsole
	var no_box: Array[StringName] = []
	for s: Dictionary in r.sections:
		if not boxes.has(s["id"] as StringName) and not no_box.has(s["id"] as StringName):
			no_box.append(s["id"] as StringName)
	var no_console: Array[StringName] = []
	for id: StringName in r.unpowered:
		if not consoles.has(id):
			no_console.append(id)
	check("P3-05 Sicherungskasten in jeder Sektion", no_box.is_empty(), "fehlt %s" % str(no_box))
	check("P3-05 Verteilerpult in Engineering je stromloser Sektion", no_console.is_empty(), "fehlt %s" % str(no_console))
	var misplaced: Array[String] = []
	for node: Node in get_tree().get_nodes_in_group(&"interactables"):
		var want: StringName = &""
		if node is SectionFuseBox and (node as SectionFuseBox).section != ShipGenerator.ELEVATOR_SECTION:
			want = (node as SectionFuseBox).section
		elif node is PowerConsole:
			want = (node as PowerConsole).own_section
		elif node is LifeSupportConsole:
			want = (node as LifeSupportConsole).own_section
		if want == &"":
			continue
		var pos: Vector3 = (node as Node3D).global_position
		var room: String = ship.room_at(pos)
		if ship.section_of(room) != want:
			misplaced.append("%s in %s %s" % [node.name, room, pos.snapped(Vector3.ONE * 0.1)])
	check("P3-05 Geräte stehen in ihrer Sektion", misplaced.is_empty(), str(misplaced))
	check("P3-05 Life-Support-Pult mit Zielen", ls != null and ls.targets.size() >= 10, str(ls.targets.size()) if ls != null else "fehlt")
	# Sperren: jede Sektion mit Sperre hat eine gesperrte Eingangstür, ihre Räume sind gesperrt.
	var wrong: Array[String] = []
	var locked: Array[String] = ship.get_locked_rooms()
	for id: Variant in r.door_locks:
		var lock: Dictionary = r.door_locks[id] as Dictionary
		var found: bool = false
		for door: Door in ship.get_section_doors(id as StringName):
			if door.has_meta(&"section_lock"):
				found = true
				if (lock["kind"] == "keycard" and door.required_item != lock["item"]) or (lock["kind"] == "wedged" and not door.wedged):
					wrong.append("%s:%s" % [id, door.lock_name()])
		if not found:
			wrong.append("%s ohne Tür" % id)
		for key: String in ship.get_room_keys():
			if ship.section_of(key) == id and not locked.has(key):
				wrong.append("%s offen" % key)
	var keycards: int = 0
	var wedged: int = 0
	for id: Variant in r.door_locks:
		if (r.door_locks[id] as Dictionary)["kind"] == "keycard":
			keycards += 1
		else:
			wedged += 1
	check("P3-05 Sperren aus dem Seed an den Eingangstüren", wrong.is_empty() and wedged >= bp.wedged_min and wedged <= bp.wedged_max,
		"Keycard %d, verkeilt %d %s" % [keycards, wedged, str(wrong) if not wrong.is_empty() else ""])
	var lines: String = "\n".join(DebugOverlay.power_lines(get_tree()))
	var shown: bool = true
	for s: Dictionary in r.sections:
		shown = shown and lines.contains(String(s["id"]))
	check("P3-05 Debug-Overlay zeigt Strom und Türen je Sektion", shown and lines.contains("AUS") and (r.door_locks.is_empty() or lines.contains("verkeilt") or lines.contains("keycard_")), lines.get_slice("\n", 1))
	# Alle Sperren lösen: danach ist jeder Raum erreichbar (Navmesh neu gebacken).
	for d: Node in get_tree().get_nodes_in_group(&"doors"):
		var door: Door = d as Door
		if door.has_meta(&"section_lock"):
			door.set_wedged(false)
			door.unlock()
	await _wait_rebake()
	# Kartenabgleich des NavigationServers läuft asynchron: bis zu 1 s auf die Verbindung warten.
	var sync_wait: float = 0.0
	while sync_wait < 1.0 and ship.get_room_keys().any(func(k: String) -> bool: return not LOCKED_ROOMS.has(k) and not _reaches(ship.player_spawn, k, ShipLevel.NAV_LAYER_WALK)):
		await frames(0.1)
		sync_wait += 0.1
	var still: Array[String] = []
	for key: String in ship.get_room_keys():
		if not LOCKED_ROOMS.has(key) and not _reaches(ship.player_spawn, key, ShipLevel.NAV_LAYER_WALK):
			var miss_path: PackedVector3Array = _path(ship.player_spawn, ship.room_walk_point(key), ShipLevel.NAV_LAYER_WALK)
			still.append("%s (Ziel %s, Ende %s)" % [key, ship.room_walk_point(key).snapped(Vector3.ONE * 0.1), miss_path[miss_path.size() - 1].snapped(Vector3.ONE * 0.1) if not miss_path.is_empty() else Vector3.INF])
	check("P3-05 Nach dem Entsperren ist jeder Raum erreichbar (Navmesh neu gebacken)", still.is_empty() and ship.get_locked_rooms().size() <= LOCKED_ROOMS.size(), "%s gesperrt %s" % [str(still), str(ship.get_locked_rooms())])


# --- P3-05 Türarten ----------------------------------------------------------------

func _item(id: StringName) -> ItemData:
	return load(ITEM_DIR % id) as ItemData


func _give(id: StringName) -> void:
	if not player.inventory.has_item(id):
		player.inventory.add_item(_item(id))


func _take(id: StringName) -> void:
	while player.inventory.has_item(id):
		player.inventory.remove_item(id)


## Eingangstür der Medbay auf dem Test-Schiff (zwischen Mittelgang und Medbay).
func _medbay_door() -> Door:
	for door: Door in ship.get_section_doors(&"medbay"):
		for key: Variant in door.get_meta(&"rooms_beside", []):
			if String(key).begins_with("ROOM_CORRIDOR"):
				return door
	return null



func _loudest(list: Array[Stimulus], label: String) -> float:
	var best: float = 0.0
	for s: Stimulus in list:
		if s.label == label:
			best = maxf(best, s.strength)
	return best


func _test_door_types() -> void:
	var door: Door = _medbay_door()
	if door == null:
		check("P3-05 Medbay-Tür gefunden", false)
		return
	door.close_door(null)
	place_player(door.global_position + Vector3(0.0, 0.0, 1.0))
	var sounds: Array[Stimulus] = []
	var listen: Callable = func(s: Stimulus) -> void: sounds.append(s)
	StimulusBus.stimulus_emitted.connect(listen)
	# Verkeilt: ohne Brecheisen zu, mit Brecheisen 2 s halten, Lärm 0,6, danach offen.
	_take(Door.CROWBAR_ITEM)
	door.set_wedged(true)
	door.interact(player)
	var stays: bool = not door.is_open and door.is_locked()
	_give(Door.CROWBAR_ITEM)
	var hold: float = door.get_hold_time(player)
	var asks: bool = door.needs_confirmation(player)
	door.interact(player)
	check("P3-05 Verkeilte Tür: nur mit Brecheisen (%.0f s, laut)" % door.crowbar_seconds, stays and absf(hold - door.crowbar_seconds) < 0.01 and asks
		and door.is_open and not door.wedged and absf(_loudest(sounds, "door_pry") - PRY_NOISE) < NOISE_EPSILON,
		"ohne zu %s, halten %.1f s, Lärm %.2f" % [stays, hold, _loudest(sounds, "door_pry")])
	_take(Door.CROWBAR_ITEM)
	# Zuschweißen: Schweißbrenner ausgewählt, 4 s; danach verschlossen, auch für das Alien.
	door.close_door(null)
	await frames(0.6)
	_give(Door.WELDER_ITEM)
	player.inventory.select(player.inventory.find_slot(Door.WELDER_ITEM))
	var weld_hold: float = door.get_hold_time(player)
	door.interact(player)
	var welded: bool = door.welded and door.is_locked() and not door.is_open
	alien.global_position = door.global_position + Vector3(0.0, 0.0, -1.0)
	alien.move_to(ship.room_walk_point("ROOM_CRYO"), ALIEN_TEST_SPEED)
	await frames(1.0)
	alien.stop_moving()
	var alien_blocked: bool = not door.is_open
	check("P3-05 Zugeschweißt: Spieler schweißt %.0f s, Alien ohne breaks_doors kommt nicht durch" % door.weld_seconds,
		welded and absf(weld_hold - door.weld_seconds) < 0.01 and alien_blocked and _loudest(sounds, "door_weld") > 0.0,
		"verschweißt %s, halten %.1f s, Alien blockiert %s" % [welded, weld_hold, alien_blocked])
	# Ohne Schweißbrenner bleibt sie zu; mit Brenner aufschneiden.
	_take(Door.WELDER_ITEM)
	door.interact(player)
	var still_welded: bool = door.welded
	_give(Door.WELDER_ITEM)
	door.interact(player)
	check("P3-05 Schweißnaht nur mit Schweißbrenner aufschneiden", still_welded and not door.welded and not door.is_locked(),
		"ohne Brenner %s, danach %s" % [still_welded, door.lock_name()])
	_take(Door.WELDER_ITEM)
	# Alien mit breaks_doors bricht eine verschweißte Tür auf (laut).
	door.set_welded(true)
	var breaks: bool = alien.data.breaks_doors
	alien.data.breaks_doors = true
	alien.global_position = door.global_position + Vector3(0.0, 0.0, -1.0)
	alien.move_to(ship.room_walk_point("ROOM_CRYO"), ALIEN_TEST_SPEED)
	await frames(1.0)
	alien.stop_moving()
	alien.data.breaks_doors = breaks
	check("P3-05 Alien mit breaks_doors bricht verschweißte Tür auf", not door.welded and door.is_open and _loudest(sounds, "door_break") > 0.0,
		"verschweißt %s, offen %s" % [door.welded, door.is_open])
	park_alien()
	# Keycard je Sektion: allgemeine Keycard reicht nicht, die passende schon.
	door.close_door(null)
	await frames(0.6)
	door.set_required_item(&"keycard_bridge")
	_give(&"keycard")
	door.interact(player)
	var generic_fails: bool = door.is_locked() and not door.is_open
	var prompt: String = door.get_prompt(player)
	_take(&"keycard")
	_give(&"keycard_bridge")
	door.interact(player)
	check("P3-05 Keycard je Sektion: nur die passende öffnet", generic_fails and not door.is_locked() and door.is_open and prompt != "",
		"allgemeine Keycard zu %s, Hinweis '%s'" % [generic_fails, prompt])
	_take(&"keycard_bridge")
	var items_ok: bool = _item(Door.CROWBAR_ITEM) != null and _item(Door.WELDER_ITEM) != null
	for id: StringName in KEYCARD_ITEMS:
		items_ok = items_ok and _item(id) != null and _item(id).id == id
	check("P3-05 Items Brecheisen, Schweißbrenner und 4 Sektions-Keycards", items_ok)
	StimulusBus.stimulus_emitted.disconnect(listen)
	door.close_door(null)
	await _wait_rebake()


# --- P3-05 Strom -------------------------------------------------------------------

func _test_power_v2() -> void:
	var lift: Elevator = ship.elevators[0]
	var section: StringName = lift.stops[1]["section"] as StringName
	var was: bool = PowerGrid.is_powered(section)
	PowerGrid.set_powered(section, false)
	var stopped: bool = not lift.can_ride(lift.stops[1]["deck"] as int, -1) and not lift.can_ride(lift.stops[1]["deck"] as int, 1)
	PowerGrid.set_powered(section, true)
	var rides: bool = lift.can_ride(lift.stops[1]["deck"] as int, -1)
	PowerGrid.set_powered(section, was)
	check("P3-05 Aufzug fährt nur mit Strom", section != &"" and stopped and rides, "Sektion '%s'" % section)
	# Stromlose Sektion: nur Notlicht.
	var lit_before: int = ship.powered_room_lights("ROOM_CRYO")
	PowerGrid.set_powered(&"medbay", false)
	await frames(0.2)
	var lit_off: int = ship.powered_room_lights("ROOM_CRYO")
	var emergency: int = 0
	for entry: Array in ship.get_emergency_lights():
		if (entry[0] as OmniLight3D).visible and ship.section_of(ship.room_at((entry[0] as Node3D).global_position)) == &"medbay":
			emergency += 1
	PowerGrid.set_powered(&"medbay", true)
	await frames(0.2)
	check("P3-05 Stromlose Sektion = nur Notlicht", lit_before > 0 and lit_off == 0 and emergency > 0 and ship.powered_room_lights("ROOM_CRYO") == lit_before,
		"Raumlicht %d -> %d, Notlichter an %d" % [lit_before, lit_off, emergency])
	# Sicherungskasten: ohne Sicherung nicht benutzbar, mit Sicherung Strom (laut), Sicherung verbraucht.
	var box := SectionFuseBox.new()
	box.section = &"medbay"
	box.interactable_id = &"test_fuse_medbay"
	ship.add_child(box)
	box.global_position = ship.room_walk_point("ROOM_CRYO")
	PowerGrid.set_powered(&"medbay", false)
	_take(SectionFuseBox.FUSE_ITEM)
	var locked_out: bool = not box.is_usable(player)
	_give(SectionFuseBox.FUSE_ITEM)
	var sounds: Array[Stimulus] = []
	var listen: Callable = func(s: Stimulus) -> void: sounds.append(s)
	StimulusBus.stimulus_emitted.connect(listen)
	var usable: bool = box.is_usable(player) and box.needs_confirmation(player)
	box.interact(player)
	StimulusBus.stimulus_emitted.disconnect(listen)
	check("P3-05 Sicherungskasten: Sicherung nötig, bringt Strom, laut", locked_out and usable and PowerGrid.is_powered(&"medbay")
		and not player.inventory.has_item(SectionFuseBox.FUSE_ITEM) and absf(_loudest(sounds, "power_up") - box.power_up_noise) < NOISE_EPSILON,
		"ohne Sicherung gesperrt %s, Lärm %.2f" % [locked_out, _loudest(sounds, "power_up")])
	box.queue_free()


# --- P3-05 Life Support ------------------------------------------------------------

func _test_life_support_seal() -> void:
	var ls := LifeSupportConsole.new()
	ls.interactable_id = &"test_life_support"
	ls.own_section = &"engineering"
	ls.targets = [&"pod_deck", &"medbay"] as Array[StringName]
	ship.add_child(ls)
	ls.global_position = ship.room_walk_point("ROOM_ENGINEERING")
	ls.cycle_target()
	var target: StringName = ls.selected_target()
	var corridor: Vector3 = ship.room_walk_point("ROOM_CORRIDOR_D2")
	var reach_before: bool = _reaches(corridor, "ROOM_CRYO", ShipLevel.NAV_LAYER_WALK)
	var sounds: Array[Stimulus] = []
	var listen: Callable = func(s: Stimulus) -> void: sounds.append(s)
	StimulusBus.stimulus_emitted.connect(listen)
	PowerGrid.set_powered(&"engineering", false)
	var needs_power: bool = not ls.can_seal()
	PowerGrid.set_powered(&"engineering", true)
	ls.interact(player)
	StimulusBus.stimulus_emitted.disconnect(listen)
	var doors: Array[Door] = ls.section_doors(target)
	var all_sealed: bool = not doors.is_empty()
	for door: Door in doors:
		all_sealed = all_sealed and door.sealed and not door.is_open and door.is_locked()
	await _wait_rebake()
	var reach_sealed: bool = _reaches(corridor, "ROOM_CRYO", ShipLevel.NAV_LAYER_WALK)
	check("P3-05 Life Support: Wahlschalter wählt Ziel, braucht Strom", target == &"medbay" and needs_power, "Ziel %s" % target)
	check("P3-05 Abschottung: alle Türen der Sektion zu, laut (%.1f)" % SEAL_NOISE, all_sealed and absf(_loudest(sounds, "door_seal") - SEAL_NOISE) < NOISE_EPSILON,
		"%d Türen, Lärm %.2f" % [doors.size(), _loudest(sounds, "door_seal")])
	check("P3-05 Abgeschottete Sektion für das Alien gesperrt (Navigation weicht aus)", reach_before and not reach_sealed and ls.seal_left > 0.0,
		"vorher %s, abgeschottet %s" % [reach_before, reach_sealed])
	var player_blocked: bool = true
	for door: Door in doors:
		door.interact(player)
		player_blocked = player_blocked and not door.is_open
	ls.seal_left = 0.05
	await frames(0.3)
	await _wait_rebake()
	var released: bool = true
	for door: Door in doors:
		released = released and not door.sealed and door.lock_name() in ["", "keycard"]
	check("P3-05 Nach %.0f s wieder offen, dann Abklingzeit %.0f s" % [ls.seal_seconds, ls.cooldown_seconds],
		player_blocked and released and ls.cooldown_left > 0.0 and not ls.can_seal() and _reaches(corridor, "ROOM_CRYO", ShipLevel.NAV_LAYER_WALK),
		"Abklingzeit %.0f s" % ls.cooldown_left)
	ls.queue_free()


# --- P3-04 Verteilung ohne Sackgassen ---------------------------------------------

func _rules() -> DistributionRules:
	return load(RULES_PATH) as DistributionRules


func _test_distribution_seeds() -> void:
	var generator := ShipGenerator.new(_blueprint())
	var rules: DistributionRules = _rules()
	var count: int = _seed_count()
	var unsolvable: Array[String] = []
	var rule_errors: Array[String] = []
	var hashes: Dictionary = {}
	var same: bool = true
	var start: int = Time.get_ticks_msec()
	for i: int in count:
		var s: int = SEED_BASE + i
		var r: ShipGenerator.Result = generator.generate(s)
		var p: ContentDistributor.Plan = ContentDistributor.plan(r, rules, s)
		if i < DETERMINISM_SEEDS.size():
			same = same and ContentDistributor.plan(r, rules, s).layout_hash == p.layout_hash
		hashes[p.layout_hash] = true
		var errs: Array[String] = ContentDistributor.check(r, rules, p)
		errs.append_array(p.errors)
		if not errs.is_empty() and unsolvable.size() < 5:
			unsolvable.append("%d: %s" % [s, "; ".join(errs)])
		var rerr: String = _distribution_rule_error(r, rules, p)
		if rerr != "" and rule_errors.size() < 5:
			rule_errors.append("%d: %s" % [s, rerr])
		ShipGenerator.free_result(r)
		if i % 50 == 49:
			await get_tree().process_frame
	var seconds: float = (Time.get_ticks_msec() - start) / 1000.0
	check("P3-04 %d Seeds: jeder der %d Fluchtwege per Graph-Prüfung lösbar" % [count, rules.escapes.size()], unsolvable.is_empty(),
		"%s %.1f s" % [str(unsolvable), seconds])
	check("P3-04 Regeln: Batterie/Medkit je Deck, Fluchtweg-Teile weit weg und auf %d Decks, Schlüssel nie hinter der eigenen Tür" % rules.escape_part_min_decks,
		rule_errors.is_empty(), str(rule_errors))
	# Gegenprobe: Keycard hinter die eigene Tür legen -> die Prüfung muss das melden.
	var caught: bool = false
	var probe_seed: int = SEED_BASE
	while not caught and probe_seed < SEED_BASE + 50:
		var r2: ShipGenerator.Result = generator.generate(probe_seed)
		var p2: ContentDistributor.Plan = ContentDistributor.plan(r2, rules, probe_seed)
		for s: Variant in r2.door_locks:
			var item: StringName = (r2.door_locks[s] as Dictionary)["item"] as StringName
			var opens: int = 0
			for o: Variant in r2.door_locks:
				if (r2.door_locks[o] as Dictionary)["item"] == item:
					opens += 1
			if opens != 1 or not rules.escapes.any(func(q: EscapeRequirement) -> bool: return q.sections.has(s as StringName)):
				continue
			for e: Dictionary in p2.entries:
				if e["id"] == item:
					e["section"] = s
			caught = not ContentDistributor.check(r2, rules, p2).is_empty()
			break
		ShipGenerator.free_result(r2)
		probe_seed += 1
	check("P3-04 Gegenprobe: Schlüssel hinter der eigenen Tür wird erkannt", caught, "Seed %d" % (probe_seed - 1))
	check("P3-04 Gleicher Seed -> gleiche Verteilung, verschiedene Seeds -> verschiedene", same and hashes.size() > count * 0.9,
		"%d verschiedene bei %d Seeds" % [hashes.size(), count])


static func _distribution_rule_error(r: ShipGenerator.Result, rules: DistributionRules, p: ContentDistributor.Plan) -> String:
	var info: Dictionary = ContentDistributor.section_info(r)
	var decks: Dictionary = {}
	for s: Dictionary in r.sections:
		decks[int(s["deck"])] = {}
	var part_decks: Dictionary = {}
	for e: Dictionary in p.entries:
		var d: int = int(e["deck"])
		if e["kind"] == ContentDistributor.KIND_ITEM:
			(decks[d] as Dictionary)[e["id"]] = int((decks[d] as Dictionary).get(e["id"], 0)) + 1
		if e["role"] == "escape":
			part_decks[d] = true
			var dist: float = ContentDistributor.distance_from_start(info, e["section"] as StringName, rules)
			if dist < rules.escape_part_min_distance:
				return "%s nur %.0f m vom Start" % [e["id"], dist]
		if e["role"] == "key":
			for s: Variant in r.door_locks:
				if s == e["section"] and (r.door_locks[s] as Dictionary)["item"] == e["id"]:
					return "%s hinter der eigenen Tür" % e["id"]
	for d: Variant in decks:
		for id: Variant in rules.min_per_deck:
			if int((decks[d] as Dictionary).get(id, 0)) < int(rules.min_per_deck[id]):
				return "Deck %d ohne %s" % [int(d) + 1, id]
	if not rules.escape_parts.is_empty() and part_decks.size() < rules.escape_part_min_decks:
		return "Fluchtweg-Teile nur auf %d Deck(s)" % part_decks.size()
	return ""


func _ship_content(gen: GeneratedShipLevel) -> void:
	if gen.content == null:
		check("P3-04 Inhalte verteilt", false, "keine Verteilung")
		return
	var wrong: Array[String] = []
	var inner: Array[String] = []
	for room: String in ship.get_locked_rooms():
		if not gen.generation.door_locks.has(ship.section_of(room)):
			inner.append(room)
	for node: Node3D in gen.content_nodes:
		var room: String = ship.room_at(node.global_position)
		var want: StringName = node.get_meta(&"content_section") as StringName
		if ship.section_of(room) != want:
			wrong.append("%s in %s (soll %s)" % [node.name, room, want])
		elif node.get_meta(&"content_role") in ["key", "escape"] and inner.has(room):
			wrong.append("%s im Büro %s" % [node.name, room])
		var floor_y: float = ship.deck_floor_y(Decks.index_at(node.global_position))
		if absf(node.global_position.y - floor_y) > HEIGHT_TOLERANCE:
			wrong.append("%s schwebt (y %.1f)" % [node.name, node.global_position.y])
	check("P3-04 Alle geplanten Inhalte im Schiff, jeweils in ihrer Sektion", gen.content_nodes.size() == gen.content.entries.size() and wrong.is_empty(),
		"%d von %d %s" % [gen.content_nodes.size(), gen.content.entries.size(), str(wrong.slice(0, 5))])
	check("P3-04 Soft-Lock-Prüfung des gebauten Schiffs", ContentDistributor.check(gen.generation, gen.distribution, gen.content).is_empty() and gen.content.errors.is_empty(),
		str(ContentDistributor.check(gen.generation, gen.distribution, gen.content)))
	# P3-08: Verstecke der Sektionen stehen in ihrer Sektion, vorn frei begehbar.
	var hide_wrong: Array[String] = []
	var per_section: Dictionary = {}
	for node: Node in get_tree().get_nodes_in_group(&"hiding_spots"):
		var hs: HidingSpot = node as HidingSpot
		var hs_sec: StringName = ship.section_of(ship.room_at(hs.global_position))
		per_section[hs_sec] = int(per_section.get(hs_sec, 0)) + 1
	for sec: StringName in VARIANT_REQUIRED:
		if int(per_section.get(sec, 0)) < MIN_HIDING_PER_SECTION:
			hide_wrong.append("%s: nur %d Verstecke" % [sec, int(per_section.get(sec, 0))])

	var kinds_seen: Dictionary = {}
	for spot: HidingSpot in gen.hiding_nodes:
		var sec: StringName = ship.section_of(ship.room_at(spot.global_position))
		kinds_seen[spot.get_kind()] = true
		if not String(spot.name).begins_with("Hide_%s_" % sec):
			hide_wrong.append("%s in %s" % [spot.name, sec])
		var front: Vector3 = spot.get_front_position()
		var nav_map: RID = spot.get_world_3d().navigation_map
		var snapped: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, front)
		if Vector2(snapped.x - front.x, snapped.z - front.z).length() > 0.5:
			hide_wrong.append("%s vorn blockiert (%s -> %s, Raum %s, rebake %s)" % [spot.name, front.snapped(Vector3.ONE * 0.01), snapped.snapped(Vector3.ONE * 0.01), ship.room_at(spot.global_position), ship.is_nav_rebaking()])
	check("P3-08/09 Bett, Kiste, Kryo-Röhre in ihren Sektionen, vorn erreichbar; >= 4 Verstecke je Varianten-Sektion",
		not gen.hiding_nodes.is_empty() and kinds_seen.size() >= 3 and hide_wrong.is_empty(),
		"%d %s %s" % [gen.hiding_nodes.size(), str(hide_wrong.slice(0, 4)), ", ".join(gen.hiding_nodes.map(func(s: HidingSpot) -> String: return "%s@%s" % [s.name, ship.room_at(s.global_position)]))])
	# P3-06: Strahlung im Reaktor, Hitze in Engineering; Wichtiges liegt nicht in Gefahrenzonen.
	var kinds: Dictionary = {}
	var hazard_wrong: Array[String] = []
	for zone_node: Node in get_tree().get_nodes_in_group(HazardZone.GROUP):
		var zone: HazardZone = zone_node as HazardZone
		var section: StringName = ship.section_of(ship.room_at(zone.global_position))
		kinds[zone.data.kind] = section
		if (zone.data.kind == &"radiation" and section != &"reactor_core") or (zone.data.kind == &"heat" and section != &"engineering"):
			hazard_wrong.append("%s in %s" % [zone.data.kind, section])
		for node: Node3D in gen.content_nodes:
			if node.get_meta(&"content_role") in ["key", "escape", "document"] and zone.contains(node.global_position) and _section_has_safe_floor(section, zone):
				hazard_wrong.append("%s in %s-Zone" % [node.name, zone.data.kind])
	check("P3-06 Gefahrenzonen: Strahlung im Reaktor, Hitze in Engineering, nichts Wichtiges darin",
		kinds.has(&"radiation") and kinds.has(&"heat") and hazard_wrong.is_empty(), "%s %s" % [kinds, hazard_wrong])
	await _ship_radiation_overlay()


## P3-10: Strahlungszonen im Reaktor stimmen mit dem Debug-Overlay überein (Anzeige-Quader =
## Schadensquader, Overlay meldet die Zone genau innerhalb des Quaders).
func _ship_radiation_overlay() -> void:
	var wrong: Array[String] = []
	var count: int = 0
	var was_debug: bool = RunState.debug_view
	RunState.debug_view = true
	var overlay: DebugOverlay = main.debug_overlay
	for zone_node: Node in get_tree().get_nodes_in_group(HazardZone.GROUP):
		var zone: HazardZone = zone_node as HazardZone
		if zone.data.kind != &"radiation":
			continue
		count += 1
		var box: AABB = zone.get_world_aabb()
		var mesh: MeshInstance3D = null
		for child: Node in zone.get_children():
			if child is MeshInstance3D:
				mesh = child as MeshInstance3D
		if mesh == null or not mesh.visible:
			wrong.append("%s ohne sichtbaren Debug-Quader" % zone.name)
			continue
		var shown: AABB = mesh.global_transform * mesh.get_aabb()
		if not shown.position.is_equal_approx(box.position) or not shown.size.is_equal_approx(box.size):
			wrong.append("%s Anzeige %s != Zone %s" % [zone.name, shown, box])
		var center: Vector3 = box.get_center()
		center.y = box.position.y
		var outside: Vector3 = center + Vector3(box.size.x * 0.5 + 0.4, 0.0, 0.0)
		for probe: Array in [[center, true], [outside, false]]:
			player.global_position = probe[0] as Vector3
			await frames(0.15)
			var text: String = overlay.get_node("%Text").text as String
			# Physik kann den Spieler aus Wänden schieben: verglichen wird mit seiner echten Position.
			var inside: bool = zone.contains(player.global_position) or _in_other_radiation(player.global_position, zone)
			if text.contains("Gefahr radiation") != inside or (bool(probe[1]) and not inside):
				wrong.append("%s Overlay %s bei %s" % [zone.name, "fehlt" if inside else "zu groß", player.global_position.snapped(Vector3.ONE * 0.1)])
	RunState.debug_view = was_debug
	place_player(ship.player_spawn, Vector3.FORWARD)
	check("P3-10 Strahlungszonen im Reaktor = Debug-Overlay (Quader und Anzeige)", count > 0 and wrong.is_empty(), "%d Zonen %s" % [count, str(wrong)])


func _in_other_radiation(pos: Vector3, except: HazardZone) -> bool:
	for zone_node: Node in get_tree().get_nodes_in_group(HazardZone.GROUP):
		var zone: HazardZone = zone_node as HazardZone
		if zone != except and zone.data.kind == &"radiation" and zone.contains(pos):
			return true
	return false
# --- P3-06 Gesundheit und Umweltgefahren --------------------------------------------

## Gibt es in der Sektion begehbare Räume außerhalb der Zone? (Sonst darf Wichtiges darin liegen.)
func _section_has_safe_floor(section: StringName, zone: HazardZone) -> bool:
	for key: String in ship.get_room_keys():
		if ship.section_of(key) == section and not zone.contains(ship.room_walk_point(key)):
			return true
	return false


func _zone(path: String, pos: Vector3) -> HazardZone:
	var zone := HazardZone.new()
	zone.data = (load(path) as HazardData).duplicate() as HazardData
	zone.size = Vector3(4.0, 2.6, 4.0)
	ship.add_child(zone)
	zone.global_position = Vector3(pos.x, pos.y, pos.z)
	return zone


## Gemessenes Gehtempo (m/s) nach `seconds` Laufen geradeaus, optional mit Sprinttaste.
func _measure_speed(sprint: bool, seconds: float) -> float:
	player.aim_locked = true
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	await frames(seconds)
	var speed: float = player.get_horizontal_speed()
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await frames(0.3)
	return speed


func _test_health_hazards() -> void:
	park_alien()
	var spot: Vector3 = ship.room_walk_point("ROOM_CORRIDOR_D2")
	place_player(spot)
	player.health.reset()
	player.restore_stamina()
	var rad: HazardZone = _zone("res://resources/hazards/radiation.tres", spot)
	await frames(1.0)
	var lost: float = player.health.max_health - player.health.health
	check("P3-06 Strahlung ohne Anzug: %.0f pro Sekunde" % rad.data.damage_per_second, absf(lost - rad.data.damage_per_second) < 0.6,
		"verloren %.2f in 1 s" % lost)
	var suit: ItemData = _item(&"radiation_suit")
	player.equip_suit(suit)
	var before: float = player.health.health
	await frames(1.0)
	check("P3-06 Strahlenanzug schützt", absf(player.health.health - before) < 0.01 and rad.is_protected(player), "%.2f -> %.2f" % [before, player.health.health])
	rad.queue_free()
	# Anzug: 20 % langsamer, kein Sprint.
	place_player(ship.room_walk_point("ROOM_CORRIDOR_D2"), Vector3.FORWARD)
	var suit_walk: float = await _measure_speed(false, 0.6)
	place_player(ship.room_walk_point("ROOM_CORRIDOR_D2"), Vector3.FORWARD)
	var suit_sprint: float = await _measure_speed(true, 0.6)
	player.unequip_suit()
	place_player(ship.room_walk_point("ROOM_CORRIDOR_D2"), Vector3.FORWARD)
	var walk: float = await _measure_speed(false, 0.6)
	check("P3-06 Im Anzug 20 % langsamer und kein Sprint", walk > 0.1 and absf(suit_walk / walk - suit.speed_factor) < 0.05 and suit_sprint <= suit_walk + 0.05,
		"gehen %.2f, Anzug %.2f, Anzug+Sprint %.2f m/s" % [walk, suit_walk, suit_sprint])
	check("P3-06 Ausziehen legt den Anzug zurück ins Inventar", player.worn_suit == null and player.inventory.has_item(&"radiation_suit"))
	# Atemreiz im Anzug doppelt.
	player.equip_suit(suit)
	var factor: float = player.get_breath_factor()
	player.worn_suit = null
	_take(&"radiation_suit")
	check("P3-06 Atemreiz im Anzug ×%.0f" % suit.breath_factor, absf(factor - suit.breath_factor) < 0.01, "Faktor %.1f" % factor)
	# Medkit heilt.
	player.health.damage(60.0, &"radiation")
	var hurt: float = player.health.health
	_give(&"medkit")
	player.request_use_item(player.inventory.find_slot(&"medkit"))
	await frames(_item(&"medkit").use_time + 0.3)
	check("P3-06 Medkit heilt (+%.0f)" % _item(&"medkit").heal_amount, player.health.health > hurt + _item(&"medkit").heal_amount - 0.5,
		"%.0f -> %.0f" % [hurt, player.health.health])
	# Tod durch Hitze: eigene Todesursache, kein Jumpscare, Run-Statistik und Playtest-CSV.
	main.playtest_log.enabled = true
	var log_path: String = main.playtest_log.get_file_path()
	DirAccess.remove_absolute(log_path)
	var heat: HazardZone = _zone("res://resources/hazards/heat.tres", ship.room_walk_point("ROOM_CORRIDOR_D2"))
	heat.data.damage_per_second = 400.0
	place_player(ship.room_walk_point("ROOM_CORRIDOR_D2"))
	await frames(0.6)
	var died: bool = player.is_dead and RunState.death_cause == &"heat"
	var info: String = (main.death_screen.get_node(^"%Info") as Label).text
	main.playtest_log.submit(0, 0, "")
	var lines: PackedStringArray = FileAccess.get_file_as_string(log_path).strip_edges().split("\n")
	var last: String = lines[lines.size() - 1] if lines.size() > 1 else ""
	check("P3-06 Tod durch Umwelt: Ursache Hitze, kein Jumpscare", died and not main.jumpscare.is_playing and info.contains(tr(&"DEATH_CAUSE_HEAT")),
		"%s, %s" % [RunState.death_cause, info.get_slice("\n", 0)])
	check("P3-06 Todesursache im Playtest-CSV", last.contains(",death,") and last.ends_with("heat"), last)
	heat.queue_free()
	player.is_dead = false
	RunState.is_dead = false
	RunState.death_cause = &""
	main.death_screen.visible = false
	main.questionnaire.visible = false
	player.health.reset()
	get_tree().paused = false



# --- P3-12 Schiffsplan-Terminal und Rettungskapsel ---------------------------------

const POD_HOLD_EXTRA: float = 0.4
const POD_TARGET_DISTANCE: float = 1.2


func _ship_map_terminals(gen: GeneratedShipLevel) -> void:
	park_alien()
	var missing: Array[String] = []
	for id: String in ["ship_map_bridge", "ship_map_d1", "ship_map_d2", "ship_map_d3"]:
		if not Interactable.find_by_id(get_tree(), StringName(id)) is ShipMapTerminal:
			missing.append(id)
	check("P3-12 Schiffsplan-Terminal auf der Brücke und je Deck", missing.is_empty(), str(missing))
	var terminal: ShipMapTerminal = Interactable.find_by_id(get_tree(), &"ship_map_d%d" % (gen.blueprint.start_deck + 1)) as ShipMapTerminal
	if terminal == null:
		return
	RunState.mark_room_visited(START_ROOM)
	place_player(terminal.global_position + terminal.global_basis.z * 1.0, -terminal.global_basis.z)
	await frames(0.3)
	player.request_interact(terminal.interactable_id)
	await frames(0.3)
	var panel: ShipMapPanel = ShipMapPanel.find(get_tree())
	var open: bool = panel != null and panel.is_open() and not get_tree().paused
	var lines: PackedStringArray = panel.get_status_lines() if panel != null else PackedStringArray()
	var text: String = "\n".join(lines)
	var unpowered: Array[String] = []
	for s: StringName in gen.generation.unpowered:
		var name_upper: String = tr(StringName("SECTION_" + String(s).to_upper())).to_upper()
		if not PowerGrid.is_powered(s) and not text.contains("%s: %s" % [name_upper, tr(&"STATUS_NO_POWER")]):
			unpowered.append(String(s))
	var step_text: bool = false
	if main.escape_manager != null:
		for s: EscapeStep in main.escape_manager.route.steps:
			step_text = step_text or text.contains(tr(s.description))
	check("P3-12 Plan öffnet am Terminal, Spiel läuft weiter, Statusmeldungen (stromlose Sektionen), keine Schritte",
		open and unpowered.is_empty() and not step_text and not lines.is_empty(), "offen %s, fehlend %s, %s" % [open, unpowered, text.replace("\n", " | ")])
	var deck_before: int = panel.shown_deck if panel != null else -1
	var key := InputEventAction.new()
	key.action = &"ui_right" if deck_before < ship.decks.size() - 1 else &"ui_left"
	key.pressed = true
	Input.parse_input_event(key)
	await frames(0.1)
	check("P3-12 Deckwechsel per Taste/Pad (ui_left/ui_right)", panel != null and panel.shown_deck != deck_before, "%d -> %d" % [deck_before, panel.shown_deck if panel != null else -1])
	check("P3-12 Kein Ziel-Panel im HUD (F5)", not main.hud.show_objective and not (main.hud.get_node(^"%Objective") as Control).visible)
	place_player(ship.room_walk_point("ROOM_CORRIDOR_D%d_NORTH" % (gen.blueprint.start_deck + 1)))
	await frames(0.3)
	check("P3-12 Weggehen schließt den Plan", panel != null and not panel.is_open())


## Fluchtziel benutzen wie ein Spieler: davor stellen, Taste halten, laute Schritte bestätigen.
func _use_escape_target(id: StringName, confirm: bool) -> void:
	var target: Interactable = Interactable.find_by_id(get_tree(), id)
	var p: Vector3 = target.get_interaction_position()
	var to_room: Vector3 = ship.room_walk_point(ship.room_at(p)) - p
	to_room.y = 0.0
	to_room = to_room.normalized() if to_room.length() > 0.01 else Vector3.BACK
	place_player(p + to_room * POD_TARGET_DISTANCE, -to_room)
	await get_tree().physics_frame
	Input.action_press(&"interact")
	player.request_interact(id)
	if confirm:
		main.hud.answer_confirmation(true)
	await frames(target.get_hold_time(player) + POD_HOLD_EXTRA)
	Input.action_release(&"interact")
	await get_tree().physics_frame


func _content_node(pred: Callable) -> Node3D:
	for node: Node3D in (ship as GeneratedShipLevel).content_nodes:
		if is_instance_valid(node) and node.is_inside_tree() and pred.call(node):
			return node
	return null


func _pick_content(node: Node3D) -> void:
	place_player(node.global_position + Vector3(0.5, 0.0, 0.0), Vector3.LEFT)
	await get_tree().physics_frame
	player.request_interact((node as Interactable).interactable_id)
	await frames(0.2)


## P3-12: Rettungskapsel von Anfang bis Ende per Teleport-Bot mit echten Interaktionen.
## Jeder Schritt muss am Objekt in der Welt erkennbar sein (Lampe/Bildschirm), ohne HUD-Ziel.
func _run_pod_bot(gen: GeneratedShipLevel) -> void:
	var escape: EscapeManager = main.escape_manager
	var tag: String = "Seed %d" % RunState.run_seed
	check("P3-12 Rettungskapsel (volle Fassung) auf dem Schiff", escape != null and escape.route != null
		and escape.route.resource_path.ends_with("escape_pod_full.tres") and escape.route.steps.size() == 4, tag)
	if escape == null:
		return
	alien.ai_enabled = false
	park_alien()
	var pod: EscapeTarget = Interactable.find_by_id(get_tree(), &"escape_pod") as EscapeTarget
	var console: PodConsole = Interactable.find_by_id(get_tree(), &"pod_console") as PodConsole
	if pod == null or console == null:
		check("P3-12 Kapsel und Startkonsole vorhanden", false, tag)
		return
	var trail: PackedStringArray = PackedStringArray()
	pod.refresh_status_lamp()
	trail.append("Start: Kapsel %s" % pod.get_status())
	# 1. Strom ins Kapseldeck (Verteilerpult in Engineering), falls nötig.
	if not PowerGrid.is_powered(&"pod_deck"):
		var power: PowerConsole = null
		for node: Node in get_tree().get_nodes_in_group(&"interactables"):
			if node is PowerConsole and (node as PowerConsole).target_section == &"pod_deck":
				power = node as PowerConsole
		if power == null:
			check("P3-12 Verteilerpult für das Kapseldeck vorhanden", false, tag)
			return
		await _use_escape_target(power.interactable_id, true)
	await frames(0.4)
	var lamp: StatusLamp = pod.get_node(^"StatusLamp") as StatusLamp
	var power_ok: bool = escape.current_step >= 1 and console._screen.text.contains("%s: %s" % [tr(&"POD_STATUS_POWER"), tr(&"STATUS_OK")]) and lamp.is_lit()
	trail.append("Strom %s" % power_ok)
	# 2. Startcode von der Brücke lesen.
	var doc: Node3D = _content_node(func(n: Node3D) -> bool: return n is DocumentPickup and (n as DocumentPickup).document.id == &"escape_startcode")
	var doc_section: StringName = ship.section_of(ship.room_at(doc.global_position)) if doc != null else &""
	if doc != null:
		await _pick_content(doc)
	await frames(0.4)
	var code_ok: bool = escape.current_step >= 2 and doc_section == &"bridge" and console._screen.text.contains(str(escape.launch_code))
	trail.append("Code %s (%s)" % [code_ok, doc_section])
	# 3. Sicherung und Werkzeug holen, Kapsel reparieren.
	var blocked_before: StringName = pod.get_status()
	for id: StringName in [&"fuse", &"tool"]:
		if not player.inventory.has_item(id):
			var item: Node3D = _content_node(func(n: Node3D) -> bool: return n is ItemPickup and (n as ItemPickup).item.id == id)
			if item != null:
				await _pick_content(item)
	await frames(0.4)
	var ready_before: StringName = pod.get_status()
	await _use_escape_target(&"escape_pod", false)
	await frames(0.4)
	var repair_ok: bool = escape.current_step >= 3 and blocked_before == &"blocked" and ready_before == &"ready" \
		and pod.get_status() == &"done" and lamp.signal_name == &"amber" and console._screen.text.contains("%s: %s" % [tr(&"POD_STATUS_HULL"), tr(&"STATUS_OK")])
	trail.append("Reparatur %s (%s -> %s -> %s)" % [repair_ok, blocked_before, ready_before, pod.get_status()])
	# 4. Start: Countdown 60 s, im Kapseldeck überleben.
	await _use_escape_target(&"pod_console", true)
	await frames(0.4)
	var counting: bool = escape.countdown_left > 55.0 and console._countdown.visible
	trail.append("Countdown %s (%.1f)" % [counting, escape.countdown_left])
	escape.countdown_left = 0.5   # Test: Wartezeit abkürzen
	await frames(1.2)
	var escaped: bool = RunState.escaped and escape.completed
	check("P3-12 Bot: Rettungskapsel von Anfang bis Ende, jeder Schritt am Objekt sichtbar (%s)" % tag,
		power_ok and code_ok and repair_ok and counting and escaped and not main.hud.show_objective, " | ".join(trail) + " | Flucht %s" % escaped)


# --- P3-11 Vegetation und EVA -----------------------------------------------------

func _test_sections_p311() -> void:
	park_alien()
	var spot: Vector3 = ship.room_walk_point("ROOM_CORRIDOR_D2")
	# Vegetation: ein sehendes Alien (der Lauscher ist blind) steht dem Spieler gegenüber, Beet dazwischen.
	player.health.reset()
	var original_data: AlienData = alien.data
	var seeing: AlienData = original_data.duplicate() as AlienData
	seeing.sight_range = 10.0
	seeing.sight_angle_deg = 360.0
	seeing.needs_light_to_see = false
	alien.data = seeing
	var eye_pos: Vector3 = spot + Vector3(-1.4, 0.0, 0.0)
	var target: Vector3 = spot + Vector3(0.4, 0.0, 0.0)
	alien.global_position = eye_pos
	alien.look_at(target, Vector3.UP)
	place_player(target)
	await frames(0.2)
	alien.global_position = eye_pos
	var seen_without: bool = alien.can_see_player()
	var patch := VegetationPatch.new()
	patch.size = Vector3(0.6, 2.0, 2.0)
	ship.add_child(patch)
	patch.global_position = spot + Vector3(-0.5, 0.0, 0.0)
	await frames(0.2)
	alien.global_position = eye_pos
	var seen_with: bool = alien.can_see_player()
	check("P3-11 Vegetation verdeckt die Sicht des Aliens", seen_without and not seen_with, "ohne %s, mit %s" % [seen_without, seen_with])
	check("P3-11 Vegetation blockiert weder Spieler noch Alien (Kollisionsmaske ohne SightBlocker)",
		player.collision_mask & VegetationPatch.SIGHT_BLOCKER_LAYER == 0 and alien.collision_mask & VegetationPatch.SIGHT_BLOCKER_LAYER == 0,
		"Spieler %d, Alien %d" % [player.collision_mask, alien.collision_mask])
	patch.queue_free()
	alien.data = original_data
	park_alien()
	# EVA ohne Anzug: Vakuum-Schaden; Magnetstiefel; Luftschall gedämpft; Lärmzone am Rumpf.
	var eva := EvaZone.new()
	eva.data = (load("res://resources/hazards/vacuum.tres") as HazardData).duplicate() as HazardData
	eva.size = Vector3(6.0, 2.6, 3.0)
	ship.add_child(eva)
	eva.global_position = spot
	place_player(ship.room_walk_point("ROOM_CORRIDOR_D2"), Vector3.FORWARD)
	player.health.reset()
	await frames(1.0)
	var lost: float = player.health.max_health - player.health.health
	check("P3-11 EVA ohne Raumanzug: Vakuum %.0f pro Sekunde" % eva.data.damage_per_second, absf(lost - eva.data.damage_per_second) < 1.0,
		"verloren %.2f in 1 s" % lost)
	check("P3-11 EVA: Luftschall gedämpft, Rumpf-Lärmfaktor %.2f" % eva.hull_noise_factor,
		EvaZone.is_muffled() and absf(StimulusBus.noise_factor_at(spot) - eva.hull_noise_factor) < 0.01,
		"gedämpft %s, Faktor %.2f" % [EvaZone.is_muffled(), StimulusBus.noise_factor_at(spot)])
	var suit: ItemData = _item(&"space_suit")
	player.equip_suit(suit)
	var before: float = player.health.health
	await frames(0.5)
	var protected: bool = absf(player.health.health - before) < 0.01
	place_player(spot, Vector3.RIGHT)
	var eva_walk: float = await _measure_speed(false, 0.4)
	player.unequip_suit()
	_take(&"space_suit")
	var expected: float = eva.magnet_boot_factor * suit.speed_factor
	var boot_factor: float = eva.magnet_boot_factor
	eva.queue_free()
	await frames(0.2)
	var muffled_after: bool = EvaZone.is_muffled()
	place_player(spot, Vector3.RIGHT)
	var walk: float = await _measure_speed(false, 0.4)
	check("P3-11 Raumanzug schützt im EVA", protected)
	check("P3-11 Magnetstiefel: Tempo ×%.2f (mit Anzug ×%.2f)" % [boot_factor, expected],
		walk > 0.1 and absf(eva_walk / walk - expected) < 0.06, "normal %.2f, EVA %.2f m/s" % [walk, eva_walk])
	check("P3-11 Nach dem EVA: Dämpfung und Tempo zurück", not muffled_after and is_equal_approx(player.environment_speed_factor, 1.0),
		"gedämpft %s, Faktor %.2f" % [muffled_after, player.environment_speed_factor])
	var steps: FootstepSurfaceMap = load("res://resources/audio/footsteps/slice_footsteps.tres") as FootstepSurfaceMap
	var water: FootstepSurface = steps.section_surfaces.get(&"hydroponics") as FootstepSurface
	check("P3-11 Hydroponik: Wasser-Untergrund lauter (Lärmfaktor > 1)", water != null and water.id == &"water" and water.noise_factor > 1.0,
		str(water.noise_factor if water != null else -1.0))
	player.health.reset()


# --- P3-07 Körper-Feedback statt Balken ---------------------------------------------

## Hält Ausdauer (und Erschöpfung) seconds lang fest und liefert [Vignette-Innenradius, Keuch-dB, Keuch-Tempo].
func _hold_stamina(value: float, seconds: float) -> Array[float]:
	var t: float = 0.0
	while t < seconds:
		player.stamina = value
		player.exhausted = value <= 0.0
		await get_tree().process_frame
		t += get_process_delta_time()
	return [main.post_fx.get_vignette_inner(), player.proximity_audio.get_pant_db(), player.proximity_audio.get_pant_pitch()]


func _test_body_feedback() -> void:
	park_alien()
	place_player(ship.room_walk_point("ROOM_CORRIDOR_D2"))
	var hud: Hud = main.hud
	var fx: PostFx = main.post_fx
	var old_values: bool = GameSettings.show_values
	GameSettings.show_values = false
	await frames(hud.minimal_show_time + hud.hint_fade + 0.5)
	var hidden: bool = not hud.are_bars_visible()
	player.request_toggle_flashlight()
	await frames(0.3)
	var flash_shown: bool = hud.are_bars_visible()
	player.request_toggle_flashlight()
	GameSettings.show_values = true
	await frames(0.2)
	var caption: String = (hud.get_node(^"%BatteryCaption") as Label).text
	check("P3-07 Keine Balken; Akku nur kurz beim Einschalten; Zahlen-Option zeigt Werte", hud.body_feedback and hidden and flash_shown and hud.are_bars_visible() and caption.contains(str(roundi(player.health.health))),
		"versteckt %s, beim Einschalten %s, Zahlen '%s'" % [hidden, flash_shown, caption])
	GameSettings.show_values = old_values
	# Ausdauer: voll -> halb leer -> leer.
	var full: Array[float] = await _hold_stamina(player.max_stamina, 1.5)
	var low: Array[float] = await _hold_stamina(player.max_stamina * 0.2, 1.5)
	var empty: Array[float] = await _hold_stamina(0.0, 1.5)
	check("P3-07 Bildränder ziehen sich mit sinkender Ausdauer zusammen", full[0] > low[0] and low[0] > empty[0],
		"Innenradius voll %.2f, wenig %.2f, leer %.2f" % [full[0], low[0], empty[0]])
	check("P3-07 Atem wird mit sinkender Ausdauer lauter und schneller", full[1] < low[1] and low[1] < empty[1] and full[2] < low[2] and low[2] < empty[2],
		"dB %.0f/%.0f/%.0f, Tempo %.2f/%.2f/%.2f" % [full[1], low[1], empty[1], full[2], low[2], empty[2]])
	player.restore_stamina()
	# Akku: unter 20 % gelblicher und flackernd; mit „Lichtblitze aus" kein Flackern.
	var style: FlashlightStyle = player.flashlight_style
	player.set_flashlight(true)
	player.battery = player.battery_seconds
	await frames(0.3)
	var full_color: Color = player.flashlight.light_color
	style.flicker_events = 0
	await frames(3.0)
	var calm_full: int = style.flicker_events
	player.battery = player.battery_seconds * 0.05
	style.flicker_events = 0
	await frames(4.0)
	var low_color: Color = player.flashlight.light_color
	var flickers: int = style.flicker_events
	var old_flash: bool = GameSettings.flashes_off
	GameSettings.flashes_off = true
	style.flicker_events = 0
	await frames(3.0)
	var calm_off: int = style.flicker_events
	GameSettings.flashes_off = old_flash
	var yellower: bool = low_color.b / maxf(low_color.r, 0.01) < full_color.b / maxf(full_color.r, 0.01) - 0.05
	check("P3-07 Lampe unter 20 %: gelblicher und flackert (höchstens 3/s), mit Blitze-aus ruhig",
		calm_full == 0 and yellower and flickers > 0 and flickers <= 4 * 3 and calm_off == 0,
		"voll %d, schwach %d Aussetzer/4 s, Blitze aus %d, Farbe %s -> %s" % [calm_full, flickers, calm_off, full_color, low_color])
	player.battery = player.battery_seconds
	# Gesundheit: Rand rot nach Schadensstärke.
	player.health.reset()
	await frames(1.5)
	var calm: float = fx.damage
	player.health.damage(30.0, &"radiation")
	# Nach dem Stoß (Schaden/s) bleibt der Anteil der fehlenden Gesundheit.
	await frames(2.5)
	var hurt: float = fx.damage
	player.health.damage(40.0, &"radiation")
	await frames(2.5)
	var worse: float = fx.damage
	check("P3-07 Roter Bildrand folgt dem Schaden", calm < 0.01 and hurt > calm and worse > hurt and fx.get_damage_shown() > 0.0,
		"%.2f / %.2f / %.2f" % [calm, hurt, worse])
	player.health.reset()


# --- P3-08 Verstecke v2 ---------------------------------------------------------------

const HIDING_KINDS: Array[String] = ["locker", "bed", "crate", "cryo"]


func _spawn_hiding(kind: String, pos: Vector3, facing: Vector3) -> HidingSpot:
	var spot: HidingSpot = (load("res://scenes/interactables/hiding_spot.tscn") as PackedScene).instantiate() as HidingSpot
	spot.data = load("res://resources/hiding/%s.tres" % kind) as HidingSpotData
	spot.interactable_id = StringName("test_hide_%s_%d" % [kind, Time.get_ticks_usec()])
	ship.add_child(spot)
	spot.global_position = pos
	spot.look_at(pos - facing, Vector3.UP)
	return spot


## Drückt und löst die Interaktion über ein echtes Eingabe-Ereignis (Taste oder Pad-Knopf).
func _press_interact(pad: bool) -> void:
	for ev: InputEvent in InputMap.action_get_events(&"interact"):
		if (ev is InputEventJoypadButton) != pad:
			continue
		var down: InputEvent = ev.duplicate() as InputEvent
		var up: InputEvent = ev.duplicate() as InputEvent
		if down is InputEventKey:
			(down as InputEventKey).pressed = true
			(up as InputEventKey).pressed = false
		else:
			(down as InputEventJoypadButton).pressed = true
			(up as InputEventJoypadButton).pressed = false
		Input.parse_input_event(down)
		await get_tree().physics_frame
		await get_tree().process_frame
		Input.parse_input_event(up)
		await get_tree().process_frame
		return


func _loudest_label(label: String, seconds: float) -> float:
	var best: Array[float] = [0.0]
	var cb: Callable = func(s: Stimulus) -> void:
		if s.label == label:
			best[0] = maxf(best[0], s.strength)
	StimulusBus.stimulus_emitted.connect(cb)
	await frames(seconds)
	StimulusBus.stimulus_emitted.disconnect(cb)
	return best[0]


func _test_hiding_kinds() -> void:
	park_alien()
	var base: Vector3 = ship.room_walk_point("ROOM_CORRIDOR_D2")
	var problems: Array[String] = []
	for kind: String in HIDING_KINDS:
		for pad: bool in [false, true]:
			var spot: HidingSpot = _spawn_hiding(kind, base + Vector3(0.0, 0.0, -1.5), Vector3.BACK)
			await get_tree().physics_frame
			place_player(spot.get_interaction_position(), Vector3.FORWARD)
			player.look_direction = (spot.global_position - player.global_position).normalized()
			player.aim_point = spot.global_position
			await frames(0.2)
			if player.current_interactable != spot:
				problems.append("%s: nicht ausgewählt" % kind)
			await _press_interact(pad)
			await frames(0.6)
			var cam: Camera3D = get_viewport().get_camera_3d()
			var local: Vector3 = spot.global_transform.affine_inverse() * cam.global_position
			var inside: bool = spot.get_interior_bounds().grow(0.05).has_point(local)
			if not player.is_hidden() or player.hiding_spot != spot:
				problems.append("%s/%s: nicht drin" % [kind, "Pad" if pad else "Taste"])
			elif not inside or absf(cam.fov - spot.data.fov) > 0.5:
				problems.append("%s: Kamera %s fov %.0f" % [kind, local, cam.fov])
			await _press_interact(pad)
			await frames(0.4)
			if player.is_hidden():
				problems.append("%s/%s: kommt nicht raus" % [kind, "Pad" if pad else "Taste"])
			spot.queue_free()
			await get_tree().physics_frame
	check("P3-08 Alle 4 Versteckarten mit Taste und Pad: rein, eigene Ansicht, raus", problems.is_empty(), str(problems))
	# Lärm beim Einsteigen und Atem je Art.
	var noise: Dictionary = {}
	for kind: String in HIDING_KINDS:
		var spot: HidingSpot = _spawn_hiding(kind, base + Vector3(0.0, 0.0, -1.5), Vector3.BACK)
		await get_tree().physics_frame
		place_player(spot.get_interaction_position())
		var enter: Array[float] = [0.0]
		var cb: Callable = func(s: Stimulus) -> void:
			if s.label == "locker":
				enter[0] = maxf(enter[0], s.strength)
		StimulusBus.stimulus_emitted.connect(cb)
		spot.interact(player)
		StimulusBus.stimulus_emitted.disconnect(cb)
		var breath: float = await _loudest_label("breath", spot.breath_interval + spot.first_breath_delay + 0.3)
		noise[kind] = [enter[0], breath]
		spot.interact(player)
		spot.queue_free()
		await get_tree().physics_frame
	var ok: bool = true
	for kind: String in HIDING_KINDS:
		var d: HidingSpotData = load("res://resources/hiding/%s.tres" % kind) as HidingSpotData
		var got: Array = noise[kind]
		ok = ok and absf(float(got[0]) - d.enter_noise) < 0.001 and absf(float(got[1]) - d.breath_noise) < 0.001
	check("P3-08 Eigener Einstiegs- und Atemlärm je Art (Kiste laut)", ok and float(noise["crate"][0]) > float(noise["locker"][0]), str(noise))
	# Sinne: Der Lauscher (nur Gehör) findet das Bett (nur gegen Sicht) öfter als den Spind.
	var search: SearchState = alien.state_machine.get_node(^"Search") as SearchState
	var old_radius: float = search.spot_radius
	search.spot_radius = 3.0
	var rates: Dictionary = {}
	for kind: String in ["bed", "locker"]:
		var spots: Array[HidingSpot] = []
		for i: int in 3:
			spots.append(_spawn_hiding(kind if i == 0 else "locker", base + Vector3(-1.5 + 1.5 * i, 0.0, -1.5), Vector3.BACK))
		await get_tree().physics_frame
		spots[0].occupant = player
		search.center = base
		search.checked.clear()
		var hits: int = 0
		var runs: int = 600
		for r: int in runs:
			if search.pick_random_spot() == spots[0]:
				hits += 1
		rates[kind] = [float(hits) / runs, search.check_chance()]
		spots[0].occupant = null
		for s: HidingSpot in spots:
			s.queue_free()
		await get_tree().physics_frame
	search.spot_radius = old_radius
	var senses: Array[StringName] = alien.data.get_senses()
	check("P3-08 Lauscher (%s) wählt in Search das unwirksame Bett öfter als den wirksamen Spind" % ", ".join(senses),
		float(rates["bed"][0]) > float(rates["locker"][0]) + 0.2 and float(rates["bed"][1]) > float(rates["locker"][1]),
		"Bett %.2f (Prüf-Chance %.2f), Spind %.2f (%.2f)" % [rates["bed"][0], rates["bed"][1], rates["locker"][0], rates["locker"][1]])
	var crate: HidingSpotData = load("res://resources/hiding/crate.tres") as HidingSpotData
	var cryo: HidingSpotData = load("res://resources/hiding/cryo.tres") as HidingSpotData
	var smeller: Array[StringName] = [HidingSpotData.SENSE_HEARING, HidingSpotData.SENSE_SMELL]
	check("P3-08 Wirksamkeit nach Sinnen (Kiste/Kryo gegen Geruch, Spind nicht)",
		crate.is_effective_against(smeller) and cryo.is_effective_against(smeller)
		and not (load("res://resources/hiding/locker.tres") as HidingSpotData).is_effective_against(smeller)
		and not (load("res://resources/hiding/bed.tres") as HidingSpotData).is_effective_against(alien.data.get_senses()))


# --- P3-09 Sektions-Varianten ---------------------------------------------------------

## Sektionen mit handgebauten Varianten und was jede Variante enthalten muss (Knotennamen).
const VARIANT_REQUIRED: Dictionary = {
	&"medbay": ["CryoPodStart"],
	&"engineering": ["PowerConsole", "FuseBox"],
	&"pod_deck": ["EscapePod", "PodConsole"],
	&"bridge": ["StartcodeTerminal", "DistressConsole", "ShipMapTerminal"],
	&"reactor_core": ["SelfDestructPanel", "FuelRodChamber", "ReactorPodSlot", "RadiationCore"],
	&"research_lab": ["SampleCage1", "SampleCage2"],
	&"crew_quarters": [],
	&"hangar": ["ShuttleDock"],
	&"hydroponics": ["Plants1", "Fog"],
	&"life_support": [],
	&"airlock": ["Eva", "OuterLockSwitch", "SuitLocker"],
}
const MIN_HIDING_PER_SECTION: int = 4
## Begehbar für die Modul-Prüfung (Spind, Kiste, Maschine blockieren).
const VARIANT_BLOCKING: String = "# LMc"


func _test_module_variants() -> void:
	var problems: Array[String] = []
	var counted: int = 0
	var bp: ShipBlueprint = load(BLUEPRINT_PATH) as ShipBlueprint
	for def: SectionDefinition in bp.sections:
		if not VARIANT_REQUIRED.has(def.id):
			continue
		if def.variants.size() < 3:
			problems.append("%s: nur %d Varianten" % [def.id, def.variants.size()])
		for scene: PackedScene in def.variants:
			var m: RoomModule = scene.instantiate() as RoomModule
			counted += 1
			for err: String in _module_errors(m, def):
				problems.append("%s: %s" % [m.module_id, err])
			m.free()
	check("P3-09/10 Je 3 Varianten (Medbay, Engineering, Kapseldeck, Brücke, Reaktor, Labor, Crew): Andockpunkte außen, geschlossen, ohne Löcher, Pflicht-Inhalte, >= %d Verstecke" % MIN_HIDING_PER_SECTION,
		problems.is_empty() and counted >= VARIANT_REQUIRED.size() * 3, "%d Varianten %s" % [counted, str(problems.slice(0, 6))])
	# Der Generator nutzt alle Varianten.
	var generator := ShipGenerator.new(bp)
	var seen: Dictionary = {}
	for s: int in 120:
		var r: ShipGenerator.Result = generator.generate(s + 1)
		for sec: Dictionary in r.sections:
			if VARIANT_REQUIRED.has(sec["id"]):
				seen["%s:%d" % [sec["id"], int(sec["variant"])]] = true
		ShipGenerator.free_result(r)
	# Variante B: Gangnetz aus Gang-Modulen; jede Tür liegt auf einem Slot (sonst ungültig).
	var tile_problems: Array[String] = []
	for s: int in 50:
		var rr: ShipGenerator.Result = generator.generate(s + 500)
		if not rr.is_valid():
			tile_problems.append("Seed %d: %s" % [s + 500, rr.errors])
		for plan: ShipDeckPlan in rr.plans:
			for m: RoomModule in plan.built_modules:
				if m.module_id != ShipGenerator.CORRIDOR_ID:
					continue
				var counts: Dictionary = m.get_meta(&"tile_counts", {}) as Dictionary
				if int(counts.get(&"corner", 0)) != 4 or int(counts.get(&"t", 0)) != 2 \
						or int(counts.get(&"straight_5", 0)) + int(counts.get(&"straight_10", 0)) < 5:
					tile_problems.append("Seed %d: %s" % [s + 500, counts])
		ShipGenerator.free_result(rr)
	check("P3-09 Gangnetz aus Modulen (4 Ecken, 2 T-Stücke, gerade Stücke 5/10, Türen auf Slots), 50 Seeds",
		tile_problems.is_empty(), str(tile_problems.slice(0, 3)))
	check("P3-09/10 Generator wählt jede der %d Varianten (120 Seeds)" % (VARIANT_REQUIRED.size() * 3), seen.size() == VARIANT_REQUIRED.size() * 3, str(seen.keys()))


func _module_errors(m: RoomModule, def: SectionDefinition) -> Array[String]:
	var errors: Array[String] = []
	var size: Vector2i = m.get_size()
	for row: String in m.rows:
		if row.length() != size.x:
			errors.append("Zeilen ungleich lang")
			break
	# Andockpunkte: auf einer Tür-Öffnung in der Außenwand, Blick nach außen.
	var starts: Array[Vector2i] = []
	for a: Marker3D in m.get_anchors():
		if not String(a.name).begins_with("door_"):
			continue
		var cells: Array[Vector2i] = ModuleFactory.opening_cells(m, a)
		var facing: Vector2i = m.anchor_facing(a)
		if cells.size() != 2:
			errors.append("%s: Öffnung %d Zellen" % [a.name, cells.size()])
			continue
		for c: Vector2i in cells:
			if m.get_cell(c) != "D":
				errors.append("%s: keine Tür bei %s" % [a.name, c])
			if m.get_cell(c + facing) != " ":
				errors.append("%s zeigt nicht nach außen" % a.name)
			starts.append(c - facing)
	if starts.is_empty():
		errors.append("kein Andockpunkt")
	# Geschlossen: Rand nur Wand oder Tür.
	for y: int in size.y:
		for x: int in size.x:
			if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
				if m.get_cell(Vector2i(x, y)) not in ["#", "D"]:
					errors.append("Rand offen bei %s" % Vector2i(x, y))
	# Ohne Löcher: jede begehbare Zelle von der Tür aus erreichbar.
	var reached: Dictionary = {}
	var todo: Array[Vector2i] = starts.duplicate()
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if reached.has(c) or VARIANT_BLOCKING.contains(m.get_cell(c)):
			continue
		reached[c] = true
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			todo.append(c + d)
	var holes: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in size.x:
			var c := Vector2i(x, y)
			if not VARIANT_BLOCKING.contains(m.get_cell(c)) and not reached.has(c):
				holes.append(c)
	if not holes.is_empty():
		errors.append("unerreichbar %s" % str(holes.slice(0, 4)))
	# Räume liegen auf Boden, Pflicht-Inhalte, Verstecke, Spawnpunkte.
	for key: String in m.rooms:
		var r: Rect2i = m.rooms[key] as Rect2i
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				if m.get_cell(Vector2i(x, y)) == "#":
					errors.append("%s: Wand im Raum bei %s" % [key, Vector2i(x, y)])
					break
	for node_name: String in VARIANT_REQUIRED[def.id]:
		if m.get_node_or_null(node_name) == null:
			errors.append("fehlt %s" % node_name)
	if def.is_start:
		var has_start: bool = false
		var r: Rect2i = m.rooms.get(def.start_room_key, Rect2i()) as Rect2i
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				has_start = has_start or m.get_cell(Vector2i(x, y)) == "P"
		if not has_start:
			errors.append("kein Start im %s" % def.start_room_key)
	var hides: int = m.get_spawn_points().filter(func(s: SpawnPoint) -> bool: return s.kind == SpawnPoint.Kind.HIDING_SPOT).size()
	for row: String in m.rows:
		hides += row.count("L")
	if hides < MIN_HIDING_PER_SECTION:
		errors.append("nur %d Verstecke" % hides)
	for kind: SpawnPoint.Kind in [SpawnPoint.Kind.ITEM, SpawnPoint.Kind.DOCUMENT]:
		if m.get_spawn_points().filter(func(s: SpawnPoint) -> bool: return s.kind == kind).size() < 1:
			errors.append("keine Spawnpunkte Art %d" % kind)
	return errors


## Budget je Variante (P3-09): misst in jedem Raum der Varianten-Sektionen Draw Calls und Dreiecke
## (nur mit Bild, nicht headless). Aufruf: --test=ship --map=ship --seed=N -- --bench-variants
func _bench_variants(gen: GeneratedShipLevel) -> void:
	if DisplayServer.get_name() == "headless":
		print("Budget-Messung braucht ein Fenster (nicht headless).")
		return
	var preset: QualityPreset = GameSettings.get_quality_preset()
	var worst: Array[String] = []
	var over: Array[String] = []
	park_alien()
	player.set_flashlight(true)
	for key: String in ship.get_room_keys():
		var sec: StringName = ship.section_of(key)
		if not VARIANT_REQUIRED.has(sec):
			continue
		place_player(ship.room_walk_point(key), Vector3.FORWARD)
		main.camera_rig.snap_to_target()
		await frames(1.0)
		var draws: int = 0
		var prims: int = 0
		var t: float = 0.0
		while t < 1.5:
			await get_tree().process_frame
			t += get_process_delta_time()
			player.look_direction = player.look_direction.rotated(Vector3.UP, 0.05)
			draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			prims = maxi(prims, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		var variant: int = -1
		for s: Dictionary in gen.generation.sections:
			if s["id"] == sec and int(s["deck"]) == Decks.index_at(ship.room_walk_point(key)):
				variant = int(s["variant"])
		var line: String = "%s (%s V%d): %d Draw Calls, %d Dreiecke" % [key, sec, variant + 1, draws, prims]
		print(line)
		worst.append(line)
		if draws > preset.max_draw_calls or prims > preset.max_primitives:
			over.append(line)
	check("P3-09 Varianten-Räume im Budget (%d Draw Calls, %d Dreiecke)" % [preset.max_draw_calls, preset.max_primitives], over.is_empty() and not worst.is_empty(), str(over))
