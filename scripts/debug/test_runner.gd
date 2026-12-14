extends Node
## Automatische Prüfung der Abnahmekriterien von Phase 1 und Screenshot-Modus.
## Aufruf (nach `--`):  --test=all | --test=restart | --shot=datei.png [--pose=start|corridor|locker|alien|debug|shaft|death|at]
## Tests starten mit:  godot --headless --fixed-fps 60 --path . -- --test=all
## Main setzt `main` vor dem Einhängen (call down, kein get_parent()).

const INVESTIGATE_TEST_FRAMES: int = 60 * 24
## Jagdtempo: schneller als Sprint, aber höchstens 10 % (Flucht bleibt möglich).
const HUNT_SPEED_MAX_RATIO: float = 1.1
# Die Node-Zahl schwankt je Seed (Raumlicht an/flackernd/tot, Props). Verglichen werden
# darum die Minima am Anfang und am Ende; ein echtes Leck wüchse um mindestens 8.
const RESTART_NODE_TOLERANCE: int = 8
## Messraster der Hörweiten-Messung (0,25 m) plus Puffer.
const DETECTION_TOLERANCE: float = 0.4
## Hörweiten laut Phase-1-Spec. Der Lauscher ist inzwischen empfindlicher eingestellt.
const SPEC_SNEAK_RANGE: float = 3.0
const SPEC_SPRINT_RANGE: float = 15.0
const HUNT_STATE_NAME: StringName = &"hunt"

var main: Main
var player: Player
var alien: Alien
var level: GrayboxLevel
var results: PackedStringArray = PackedStringArray()
var failures: int = 0
var _args: Dictionary = {}
## Gezielte Auswahl (TestCatalog, --test=unit:…/impact:…); leer = volle Suite.
var _only: Array[String] = []


func _ready() -> void:
	player = main.player
	alien = main.alien
	level = main.level
	var args: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	_args = args
	if args.has("shot"):
		_shot(String(args["shot"]), String(args.get("pose", "start")))
	elif String(args.get("test", "")) == "restart":
		_restart_test()
	else:
		_run_all()


func check(name: String, ok: bool, detail: String = "") -> void:
	var line: String = "%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail]
	results.append(line)
	print(line)
	if not ok:
		failures += 1


## True, wenn die Testfunktion in diesem Lauf dran ist (siehe TestCatalog).
func _want(fn: String) -> bool:
	return _only.is_empty() or _only.has(fn)


func frames(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		await get_tree().physics_frame


func cell(x: float, y: float) -> Vector3:
	return Vector3(x + 0.5, 0.0, y + 0.5)


func place_player(pos: Vector3, look: Vector3 = Vector3.FORWARD) -> void:
	if player.is_hidden():
		player.hiding_spot.interact(player)
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.look_direction = look.normalized()
	player.aim_locked = true


func reset_alien(pos: Vector3, state: StringName = &"patrol") -> void:
	alien.global_position = pos
	alien.velocity = Vector3.ZERO
	alien.noise_memory.clear()
	alien.stop_moving()
	alien.state_machine.transition_to(state, {"position": pos, "center": pos})
	alien.stop_moving()


func revive() -> void:
	if player.is_dead or RunState.is_dead:
		print("  (Hinweis: Spieler war tot, wird für den nächsten Test wiederbelebt)")
	player.is_dead = false
	RunState.is_dead = false
	main.death_screen.visible = false


func release_all() -> void:
	for a: String in ["move_left", "move_right", "move_forward", "move_back", "sprint"]:
		Input.action_release(a)
	player.sneak_toggled = false


# -----------------------------------------------------------------------------

func _run_all() -> void:
	await frames(0.5)
	alien.ai_enabled = false
	_only = TestCatalog.selected_functions("p1")
	if _want("_test_seed"):
		await _test_seed()
	if _want("_test_movement"):
		await _test_movement()
	if _want("_test_vision"):
		await _test_vision()
	if _want("_test_door_walk"):
		await _test_door_walk()
	if _want("_test_navigation"):
		await _test_navigation()
	if _want("_test_stimulus"):
		await _test_stimulus()
	if _want("_test_listener"):
		await _test_listener()
	revive()
	if _want("_test_radio"):
		await _test_radio()
	if _want("_test_bottle"):
		await _test_bottle()
	revive()
	if _want("_test_locker"):
		await _test_locker()
	revive()
	if _want("_test_catch"):
		await _test_catch()
	print("\n==== %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)


func _test_seed() -> void:
	var saved: int = RunState.run_seed
	RunState.start_run(4242)
	var a: Array[int] = []
	for i: int in 8:
		a.append(RunState.rng.randi())
	RunState.start_run(4242)
	var b: Array[int] = []
	for i: int in 8:
		b.append(RunState.rng.randi())
	RunState.start_run(4243)
	var c: int = RunState.rng.randi()
	check("P1-01 gleicher Seed = gleiche Folge", a == b and c != a[0], str(a.slice(0, 3)))
	RunState.start_run(saved)
	check("P1-01 Physik-Ebenen benannt", ProjectSettings.get_setting("layer_names/3d_physics/layer_5") == "SoundOcclusion")
	var actions: Array[String] = ["move_forward", "move_back", "move_left", "move_right", "sneak", "sprint", "interact", "use_item", "throw_item", "toggle_flashlight", "slot_1", "slot_2", "slot_3", "slot_4"]
	var missing: Array[String] = []
	for act: String in actions:
		if not InputMap.has_action(act):
			missing.append(act)
			continue
		var has_key: bool = false
		var has_pad: bool = false
		for ev: InputEvent in InputMap.action_get_events(act):
			has_key = has_key or ev is InputEventKey or ev is InputEventMouseButton
			has_pad = has_pad or ev is InputEventJoypadButton or ev is InputEventJoypadMotion
		if not (has_key and has_pad):
			missing.append(act)
	check("P1-01 Input Map komplett (Tastatur/Maus + Controller)", missing.is_empty(), str(missing))


func _measure_speed(dir: String, seconds: float) -> float:
	Input.action_press(dir)
	await frames(0.3)
	var start: Vector3 = player.global_position
	await frames(seconds)
	var d: float = Vector2(player.global_position.x - start.x, player.global_position.z - start.z).length()
	Input.action_release(dir)
	await frames(0.3)
	return d / seconds


func _test_movement() -> void:
	place_player(cell(10, 12), Vector3.RIGHT)   # north corridor, 24 m long
	await frames(0.2)
	player.sneak_toggled = true
	var sneak: float = await _measure_speed("move_right", 1.0)
	player.sneak_toggled = false
	var walk: float = await _measure_speed("move_right", 1.0)
	place_player(cell(10, 12), Vector3.RIGHT)
	Input.action_press("sprint")
	player.stamina = 100.0
	var sprint: float = await _measure_speed("move_right", 1.5)
	var stamina_after: float = player.stamina
	Input.action_release("sprint")
	check("P1-02 Schleichen 1,5 m/s", absf(sneak - 1.5) < 0.15, "%.2f" % sneak)
	check("P1-02 Gehen 2 m/s (bis 2026-12-14: 3 m/s)", absf(walk - 2.0) < 0.2, "%.2f" % walk)
	check("P1-02 Sprinten 5,5 m/s", absf(sprint - 5.5) < 0.3, "%.2f" % sprint)
	check("P1-02 Sprint kostet 20/s", stamina_after < 100.0 - 20.0 * 1.5 and stamina_after > 100.0 - 20.0 * 2.2, "%.1f" % stamina_after)
	# Leerlaufen: Sprint muss bei 0 enden.
	place_player(cell(10, 12), Vector3.RIGHT)
	player.stamina = 6.0
	Input.action_press("sprint")
	var dry: float = await _measure_speed("move_right", 1.0)
	Input.action_release("sprint")
	check("P1-02 Sprint stoppt bei Ausdauer 0", player.exhausted or dry < 4.0, "Tempo %.2f, erschöpft=%s" % [dry, player.exhausted])
	var before: float = player.stamina
	await frames(2.0)
	check("P1-02 Regeneration nach 1 s Pause", player.stamina > before + 10.0, "%.1f -> %.1f" % [before, player.stamina])
	release_all()


func _test_vision() -> void:
	var vision: VisionCone = main.vision
	var obj: Node3D = level.vision_test_object
	var obj_pos: Vector3 = obj.global_position
	# Spieler in der Kryo-Bucht, 5 m westlich des Testobjekts.
	place_player(Vector3(obj_pos.x - 5.0, 0.0, obj_pos.z + 1.0), Vector3.RIGHT)
	await frames(0.1)
	await get_tree().process_frame
	var seen_front: bool = obj.visible
	player.look_direction = Vector3.LEFT
	await frames(0.1)
	await get_tree().process_frame
	var seen_back: bool = obj.visible
	# Hinter einer Wand: vom Nordkorridor unter der Kryo-Bucht nach Norden blickend.
	place_player(Vector3(obj_pos.x, 0.0, 12.5), Vector3.FORWARD)
	await frames(0.1)
	await get_tree().process_frame
	var seen_wall: bool = obj.visible
	check("P1-04 Testobjekt im Kegel sichtbar", seen_front)
	check("P1-04 Testobjekt hinter dem Spieler unsichtbar", not seen_back)
	check("P1-04 Testobjekt hinter Wand unsichtbar", not seen_wall)
	check("P1-04 Taschenlampe mit Schatten", player.flashlight.shadow_enabled)
	var b0: float = player.battery
	player.set_flashlight(true)
	await frames(1.0)
	check("P1-04 Batterie läuft ab (120 s)", player.battery < b0 and player.battery_seconds == 120.0, "%.1f" % player.battery)
	player.set_flashlight(false)
	check("P1-04 toggle_flashlight schaltet aus", not player.flashlight.visible)
	player.set_flashlight(true)
	vision.set_process(true)


## Geht durch jede Tür mit mehreren Blickrichtungen und prüft, dass die Sichtmaske gültig bleibt.
func _test_door_walk() -> void:
	var vision: VisionCone = main.vision
	var cam: Camera3D = get_viewport().get_camera_3d()
	var before: int = vision.failed_polygons
	var samples: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"doors"):
		var door: Door = node as Door
		var across: Vector3 = door.global_basis.z
		for look_i: int in 8:
			var ang: float = TAU * look_i / 8.0
			for step: int in 21:
				var p: Vector3 = door.global_position + across * lerpf(-1.6, 1.6, step / 20.0)
				place_player(Vector3(p.x, 0.0, p.z), Vector3(cos(ang), 0.0, sin(ang)))
				main.camera_rig.snap_to_target()
				vision.update_hits()
				vision.update_polygon(cam)
				samples += 1
	check("Sichtmaske bleibt beim Durchgehen von Türen gültig", vision.failed_polygons == before, "%d von %d Positionen fehlerhaft" % [vision.failed_polygons - before, samples])


func _test_navigation() -> void:
	var map: RID = alien.get_world_3d().navigation_map
	var unreachable: Array[String] = []
	for key: String in level.get_room_keys():
		var target: Vector3 = level.room_center(key)
		var path: PackedVector3Array = NavigationServer3D.map_get_path(map, level.alien_spawn, target, true)
		if path.is_empty() or Vector2(path[-1].x - target.x, path[-1].z - target.z).length() > 0.6:
			unreachable.append(key)
	check("P1-05 Pfad zu jedem Raum", unreachable.is_empty(), str(unreachable))
	var shaft: Vector3 = level.get_shaft_center()
	var closest: Vector3 = NavigationServer3D.map_get_closest_point(map, shaft)
	check("P1-05 Schacht nicht im Navmesh", Vector2(closest.x - shaft.x, closest.z - shaft.z).length() > 1.0, "nächster Punkt %.1f m" % Vector2(closest.x - shaft.x, closest.z - shaft.z).length())
	# Ein echter NavigationAgent3D (der Alien-Körper) läuft in jeden Raum und öffnet unterwegs Türen.
	var reached: Array[String] = []
	alien.global_position = level.alien_spawn
	var order: Array[String] = ["ROOM_CARGO", "ROOM_CORRIDOR_S", "ROOM_ENGINEERING", "ROOM_CORRIDOR_N", "ROOM_LAB", "ROOM_CRYO", "ROOM_STORAGE", "ROOM_QUARTERS"]
	for key: String in order:
		alien.move_to(level.room_center(key), 6.0)
		for i: int in 60 * 15:
			await get_tree().physics_frame
			if alien.is_at_target():
				break
		if level.room_at(alien.global_position) == key:
			reached.append(key)
		else:
			print("  (Hinweis: %s nicht erreicht, Alien bei %s in %s)" % [key, str(alien.global_position.snapped(Vector3.ONE * 0.1)), level.room_at(alien.global_position)])
	alien.stop_moving()
	check("P1-05 NavigationAgent3D erreicht jeden Raum", reached.size() == order.size(), "%d/%d %s" % [reached.size(), order.size(), str(reached)])
	# Türen schalten um und machen Lärm 0,3.
	var door: Door = get_tree().get_first_node_in_group(&"doors") as Door
	var heard: Array[float] = []
	var cb: Callable = func(s: Stimulus) -> void: heard.append(s.strength)
	StimulusBus.stimulus_emitted.connect(cb)
	var was_open: bool = door.is_open
	door.interact(player)
	StimulusBus.stimulus_emitted.disconnect(cb)
	check("P1-05 Tür öffnet/schließt mit Geräusch 0,3", door.is_open != was_open and heard.has(0.3), str(heard))


func _test_stimulus() -> void:
	var world: World3D = alien.get_world_3d()
	var s: Stimulus = Stimulus.create(Stimulus.Type.SOUND, cell(24, 12), 0.7)
	var open_side: Dictionary = StimulusBus.perceived_strength(s, cell(24, 12) + Vector3(4.0, 0.0, 0.0), world)
	var wall_side: Dictionary = StimulusBus.perceived_strength(s, cell(24, 12) + Vector3(0.0, 0.0, -4.0), world)
	var ratio: float = float(wall_side["value"]) / float(open_side["value"])
	check("P1-06 Wand halbiert den Wert", int(wall_side["walls"]) == 1 and absf(ratio - 0.5) < 0.01,
		"offen %.3f, Wand %.3f (%d Wand)" % [open_side["value"], wall_side["value"], wall_side["walls"]])
	var two: Dictionary = StimulusBus.perceived_strength(s, cell(24, 5), world)
	check("P1-06 Mehrere Raumgrenzen zählen einzeln", int(two["walls"]) >= 1, "%d Wände" % two["walls"])
	var labels: Array[String] = []
	var cb: Callable = func(st: Stimulus) -> void: labels.append("%s=%.2f" % [st.label, st.strength])
	StimulusBus.stimulus_emitted.connect(cb)
	place_player(cell(10, 12), Vector3.RIGHT)
	player.sneak_toggled = true
	await _measure_speed("move_right", 1.4)
	player.sneak_toggled = false
	await _measure_speed("move_right", 1.0)
	Input.action_press("sprint")
	player.stamina = 100.0
	await _measure_speed("move_left", 1.0)
	Input.action_release("sprint")
	StimulusBus.stimulus_emitted.disconnect(cb)
	check("P1-06 Schritte senden 0,05 / 0,25 / 0,7", labels.has("step_sneak=0.05") and labels.has("step_walk=0.25") and labels.has("step_sprint=0.70"), str(labels))
	release_all()


## Sucht die größte Distanz, bei der ein einzelner Schritt den Lauscher jagen lässt.
func _detection_range(mode: Player.MoveMode, flashlight: bool) -> float:
	player.set_flashlight(flashlight)
	var best: float = 0.0
	var d: float = 1.5
	while d <= alien.data.hearing_radius:
		var alien_pos: Vector3 = cell(9, 12)
		reset_alien(alien_pos)
		place_player(alien_pos + Vector3(d, 0.0, 0.0), Vector3.RIGHT)
		await get_tree().physics_frame
		player.move_mode = mode
		player.call(&"_emit_step")
		await get_tree().physics_frame
		if alien.current_state_name() == &"hunt":
			best = d
		d += 0.25
	return best


func _expected_range(noise: float) -> float:
	var data: AlienData = alien.data
	return minf(StimulusBus.audible_radius(noise * data.hearing_sensitivity, data.hearing_threshold), data.hearing_radius)


func _test_listener() -> void:
	alien.ai_enabled = true
	# Alien bleibt während der Messung an Ort und Stelle.
	var sneak: float = await _detection_range(Player.MoveMode.SNEAK, false)
	var sneak_lit: float = await _detection_range(Player.MoveMode.SNEAK, true)
	var walk: float = await _detection_range(Player.MoveMode.WALK, false)
	var sprint: float = await _detection_range(Player.MoveMode.SPRINT, false)
	var sprint_lit: float = await _detection_range(Player.MoveMode.SPRINT, true)
	# Erwartete Hörweiten folgen aus listener.tres (Empfindlichkeit, Schwelle, Radius).
	var data: AlienData = alien.data
	var sneak_expected: float = _expected_range(player.sneak_noise)
	var sprint_expected: float = _expected_range(player.sprint_noise)
	check("P1-08 Schleichen bemerkt ab erwarteter Weite (empfindlicher als Spec 3 m)", absf(sneak - sneak_expected) <= DETECTION_TOLERANCE and sneak > SPEC_SNEAK_RANGE, "%.2f m (erwartet %.2f m)" % [sneak, sneak_expected])
	check("P1-08 Sprinten bemerkt ab erwarteter Weite (empfindlicher als Spec 15 m)", absf(sprint - sprint_expected) <= DETECTION_TOLERANCE and sprint > SPEC_SPRINT_RANGE, "%.2f m (erwartet %.2f m, Gehen %.2f m)" % [sprint, sprint_expected, walk])
	check("P1-08 Licht hat keinen Einfluss", is_equal_approx(sneak, sneak_lit) and is_equal_approx(sprint, sprint_lit), "%.2f/%.2f" % [sneak_lit, sprint_lit])
	check("P1-08 listener.tres Werte", data.sight_range == 0.0 and data.hunt_speed > player.sprint_speed and data.hunt_speed <= player.sprint_speed * HUNT_SPEED_MAX_RATIO and data.attracted_by == [Stimulus.Type.SOUND, Stimulus.Type.VIBRATION])
	# Zustandsfluss: hunt -> search, wenn die Spur kalt wird.
	reset_alien(cell(12, 12))
	alien.state_machine.transition_to(&"hunt", {"position": cell(16, 12)})
	place_player(cell(3, 25), Vector3.RIGHT)
	var seq: Array[String] = []
	for i: int in 60 * 6:
		await get_tree().physics_frame
		var st: String = String(alien.current_state_name())
		if seq.is_empty() or seq[-1] != st:
			seq.append(st)
	check("P1-07 Hunt -> Search nach Spurverlust", seq.has("search"), str(seq))
	# Fremdes Geräusch untersuchen, nach ~10 s Suche zurück zu patrol.
	reset_alien(cell(12, 12))
	StimulusBus.emit_sound(cell(16, 12), 0.5, null, false, "test")
	seq.clear()
	# Zeitfenster mit Puffer: die Suche kann zufällig noch bis zu 2 Spinde prüfen.
	for i: int in INVESTIGATE_TEST_FRAMES:
		await get_tree().physics_frame
		var st: String = String(alien.current_state_name())
		if seq.is_empty() or seq[-1] != st:
			seq.append(st)
	check("P1-07 Investigate -> Patrol", seq.size() >= 2 and seq[0] == "investigate" and seq.has("patrol"), str(seq))
	# Berührung tötet auch außerhalb der Jagd (Bug: Alien stand am Spieler und tat nichts).
	revive()
	reset_alien(cell(12, 12), &"search")
	place_player(cell(12, 12) + Vector3(0.7, 0.0, 0.0), Vector3.LEFT)
	await frames(0.3)
	check("Berührung im Zustand Search tötet", player.is_dead, String(alien.current_state_name()))
	revive()
	# Beschleunigung: aus dem Stand braucht das Alien über 1 s bis zum Jagdtempo.
	reset_alien(cell(12, 12))
	place_player(cell(30, 12), Vector3.RIGHT)
	alien.state_machine.transition_to(&"hunt", {"position": cell(30, 12)})
	await frames(0.5)
	var early: float = Vector2(alien.velocity.x, alien.velocity.z).length()
	await frames(2.0)
	var late: float = Vector2(alien.velocity.x, alien.velocity.z).length()
	check("Alien beschleunigt (0,5 s: langsamer als Sprint, 2,5 s: Jagdtempo)", early < player.sprint_speed and late > player.sprint_speed, "%.2f -> %.2f m/s" % [early, late])
	revive()
	# Bug: Das Alien jagte nur zur letzten Schrittposition und blieb knapp hinter dem
	# stehenden Spieler stehen. Mit Nahsinn läuft es bis an ihn heran.
	reset_alien(cell(12, 12))
	place_player(cell(16, 12), Vector3.RIGHT)
	alien.state_machine.transition_to(&"hunt", {"position": cell(14, 12)})
	await frames(4.0)
	check("Jagd: Alien erreicht auch den stehenden Spieler hinter der letzten Spur", player.is_dead, "%s, %.2f m" % [alien.current_state_name(), alien.flat_distance_to(player.global_position)])
	revive()
	# Bug: Das Alien hörte seine eigene Tür und wechselte mitten in der Jagd zu Investigate.
	var own_door: Door = get_tree().get_first_node_in_group(&"doors") as Door
	if own_door.is_open:
		own_door.close_door(null)
	reset_alien(own_door.global_position + Vector3(1.5, 0.0, 1.5))
	place_player(cell(3, 25), Vector3.RIGHT)
	alien.state_machine.transition_to(&"hunt", {"position": cell(30, 12)})
	own_door.open_door(alien)
	await frames(0.3)
	check("Jagd: eigene Tür lenkt das Alien nicht ab", alien.current_state_name() == HUNT_STATE_NAME, String(alien.current_state_name()))
	reset_alien(cell(12, 12))
	reset_alien(cell(12, 12))
	# Präsenz-Klicken.
	var clicks: Array[int] = [0]
	var cb: Callable = func() -> void: clicks[0] += 1
	alien.presence_sound_played.connect(cb)
	await frames(9.0)
	alien.presence_sound_played.disconnect(cb)
	clicks = [clicks[0]]
	check("P1-08 Klickgeräusch alle 2-4 s", clicks[0] >= 2 and clicks[0] <= 5, "%d Klicks in 9 s" % clicks[0])


func _test_radio() -> void:
	# Eigene Vorbedingung (Test läuft auch einzeln): Lauscher-KI an.
	alien.ai_enabled = true
	var ok_runs: int = 0
	var details: PackedStringArray = PackedStringArray()
	var starts: Array[Vector3] = [cell(27, 12), cell(28, 20), cell(30, 12)]
	for start: Vector3 in starts:
		# Funkgerät im Maschinenraum, Spieler weit weg. Das Alien zuerst wegsetzen: Es würde
		# den Spieler sonst beim Ablegen im Maschinenraum per Berührung fangen.
		revive()
		reset_alien(start)
		place_player(cell(37, 15), Vector3.LEFT)
		await frames(0.05)
		var slot_index: int = player.inventory.find_slot(&"radio")
		player.inventory.select(slot_index)
		var logic: RadioLogic = player.inventory.slots[slot_index].logic as RadioLogic
		if is_instance_valid(logic.placed):
			logic.placed.interact(player)
		player.inventory.use_selected(player)       # place
		var radio: WorldRadio = logic.placed
		place_player(cell(3, 15), Vector3.RIGHT)       # walk away (teleport) to the storage room
		reset_alien(start)
		await frames(0.5)
		player.inventory.use_selected(player)       # trigger remotely
		var arrived: bool = false
		for i: int in 60 * 14:
			await get_tree().physics_frame
			if level.room_at(alien.global_position) == "ROOM_ENGINEERING":
				arrived = true
				break
		details.append("%s->%s" % [level.room_at(start), level.room_at(alien.global_position)])
		if arrived:
			ok_runs += 1
		await frames(8.0)
		radio.interact(player)                      # pick it up again
		await frames(0.1)
	check("P1-09 Radio lockt den Lauscher in einen anderen Raum (3/3)", ok_runs == starts.size(), str(details))
	check("P1-09 Radio wieder im Inventar", player.inventory.count_of(&"radio") == 1)


func _test_bottle() -> void:
	place_player(cell(12, 12), Vector3.RIGHT)
	reset_alien(cell(30, 25))
	alien.ai_enabled = false
	var sounds: Array[String] = []
	var cb: Callable = func(s: Stimulus) -> void: sounds.append("%s=%.2f" % [s.label, s.strength])
	StimulusBus.stimulus_emitted.connect(cb)
	player.aim_point = cell(20, 12)
	var idx: int = player.inventory.find_slot(&"bottle")
	var before: int = player.inventory.count_of(&"bottle")
	player.inventory.select(idx)
	player.inventory.throw_selected(player)
	await frames(2.0)
	StimulusBus.stimulus_emitted.disconnect(cb)
	check("P1-09 Flasche zerschellt mit SOUND 0,6", sounds.has("bottle=0.60"), str(sounds))
	check("P1-09 Flasche verbraucht", player.inventory.count_of(&"bottle") == before - 1)
	alien.ai_enabled = true


func _test_locker() -> void:
	# Eigene Vorbedingung (Test läuft auch einzeln): Lauscher-KI an.
	alien.ai_enabled = true
	var spot: HidingSpot = null
	for n: Node in get_tree().get_nodes_in_group(&"hiding_spots"):
		var h: HidingSpot = n as HidingSpot
		if level.room_at(h.global_position) == "ROOM_CRYO":
			spot = h
			break
	var checks: Array[String] = []
	for n: Node in get_tree().get_nodes_in_group(&"hiding_spots"):
		(n as HidingSpot).checked.connect(func(_by: Node, found: bool) -> void: checks.append("found" if found else "empty"))
	# 1) Versteckter Spieler wird von einem jagenden Alien, das vorbeiläuft, nicht gefangen.
	place_player(spot.get_front_position(), -spot.get_facing())
	await frames(0.05)
	player.interact()
	await frames(0.1)
	check("P1-09 Spieler steigt in den Spind", player.is_hidden())
	var others_quiet: bool = true
	for n: Node in get_tree().get_nodes_in_group(&"hiding_spots"):
		if n != spot and (n as HidingSpot).is_heartbeat_playing():
			others_quiet = false
	check("Atmen/Herzschlag laufen nur im besetzten Spind", spot.is_heartbeat_playing() and others_quiet)
	var breath: Array[float] = []
	var cb: Callable = func(s: Stimulus) -> void:
		if s.label == "breath":
			breath.append(s.debug_perceived)
	StimulusBus.stimulus_emitted.connect(cb)
	reset_alien(spot.get_front_position(3.0))
	alien.state_machine.transition_to(&"hunt", {"position": spot.get_front_position(1.2)})
	var hunted_past: bool = false
	for i: int in 60 * 3:
		await get_tree().physics_frame
		if alien.current_state_name() == &"hunt" and alien.flat_distance_to(player.global_position) < 2.5:
			hunted_past = true
		if player.is_dead:
			break
	StimulusBus.stimulus_emitted.disconnect(cb)
	var found_by_touch: bool = player.is_dead and not checks.has("found")
	var breath_heard: bool = false
	for b: float in breath:
		breath_heard = breath_heard or b >= alien.data.hearing_threshold
	check("P1-09 Atemgeräusch 0,02 wird nicht gehört", not breath.is_empty() and not breath_heard, str(breath))
	check("P1-09 Im Spind kein Fund durch Berührung", hunted_past and not found_by_touch, "Alien kam in Hunt auf <2,5 m heran, Tod nur durch Prüfung: %s" % str(checks))
	# 2) Search findet den Spieler nur, wenn es genau diesen Spind prüft.
	if player.is_dead:
		revive()
	if not player.is_hidden():
		place_player(spot.get_front_position(), -spot.get_facing())
		await frames(0.05)
		player.interact()
	checks.clear()
	# Hinweis: Das Alien hat die Spindtür gehört und öffnet diesen Spind gezielt.
	var search: SearchState = alien.state_machine.states[&"search"] as SearchState
	var chance_before: float = search.suspect_check_chance
	search.suspect_check_chance = 1.0
	reset_alien(spot.get_front_position(4.0), &"search")
	alien.heard_locker_position = spot.global_position
	alien.heard_locker_time = Time.get_ticks_msec()
	alien.state_machine.transition_to(&"search", {"center": spot.global_position})
	for i: int in 60 * 25:
		await get_tree().physics_frame
		if player.is_dead:
			break
	search.suspect_check_chance = chance_before
	check("P1-09 Gefunden nur durch gezielte Spindprüfung", player.is_dead and checks.has("found"), str(checks))
	# 3) Ohne Hinweis ist der eigene Spind nicht automatisch die erste Wahl.
	search.center = spot.global_position
	search.checked.clear()
	var hits: int = 0
	var picks: int = 200
	for i: int in picks:
		if search.pick_random_spot() == spot:
			hits += 1
	check("Ohne Hinweis wählt Search zufällig unter den Spinden im Umkreis", float(hits) / picks < 0.6, "eigener Spind in %d von %d Wahlen" % [hits, picks])
	check("Ohne Hinweis höchstens %d Spinde pro Suche" % search.max_spot_checks, search.max_spot_checks <= 2)
	# 4) Schleichend einsteigen ist leiser. Das suchende Alien steht noch am Spind und würde
	# den Spieler beim Aussteigen per Berührung fangen: wegsetzen.
	reset_alien(level.alien_spawn)
	if player.is_dead:
		revive()
	if player.is_hidden():
		player.interact()
	await frames(0.3)
	await frames(spot.loop_fade_out)
	var any_loop: bool = false
	for n: Node in get_tree().get_nodes_in_group(&"hiding_spots"):
		any_loop = any_loop or (n as HidingSpot).is_heartbeat_playing()
	check("Außerhalb des Spinds kein Atmen/Herzschlag", not any_loop)
	var enter_sounds: Array[float] = []
	var cb2: Callable = func(st: Stimulus) -> void:
		if st.label == "locker":
			enter_sounds.append(st.strength)
	StimulusBus.stimulus_emitted.connect(cb2)
	place_player(spot.get_front_position(), -spot.get_facing())
	player.sneak_toggled = true
	await frames(0.05)
	player.interact()
	await frames(0.1)
	player.sneak_toggled = false
	StimulusBus.stimulus_emitted.disconnect(cb2)
	check("Schleichend in den Spind: Geräusch 0,04 statt 0,12", enter_sounds.size() == 1 and is_equal_approx(enter_sounds[0], spot.enter_noise_sneak), str(enter_sounds))
	if player.is_hidden():
		player.interact()
	await frames(0.3)


func _test_catch() -> void:
	# Eigene Vorbedingung (Test läuft auch einzeln): Lauscher-KI an.
	alien.ai_enabled = true
	place_player(cell(12, 12), Vector3.RIGHT)
	reset_alien(cell(16, 12))
	alien.state_machine.transition_to(&"hunt", {"position": cell(12, 12)})
	await frames(2.0)
	var died_signal: bool = RunState.is_dead
	check("P1-10 Tod meldet RunState (Todesbildschirm)", died_signal)
	var death: CanvasLayer = main.death_screen
	check("P1-10 Todesbildschirm sichtbar", death.visible)


# --- Neustart-Test ---------------------------------------------------------------

func _restart_test() -> void:
	var it: int = int(RunState.get_meta(&"restart_iter", 0))
	var mem: Array = RunState.get_meta(&"restart_mem", []) as Array
	await frames(0.6)
	mem.append([OS.get_static_memory_usage(), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), RunState.run_seed])
	RunState.set_meta(&"restart_mem", mem)
	if it >= 12:
		var ok: bool = true
		var seeds: Dictionary = {}
		for m: Array in mem:
			seeds[m[3]] = true
		var first: Array = mem[2] as Array
		var last: Array = mem[-1] as Array
		var mem_growth: float = (float(last[0]) - float(first[0])) / 1048576.0
		var obj_growth: int = int(last[1]) - int(first[1])
		# Minimum der letzten 4 gegen Minimum der ersten 4 Runs (nach Aufwärmen): die Seed-
		# Schwankung hebt sich auf, ein echtes Leck hebt auch das Minimum.
		var node_growth: int = _min_nodes(mem.slice(-4)) - _min_nodes(mem.slice(2, 6))
		print("Speicher je Run (MB, Objekte, Nodes, Seed):")
		for m: Array in mem:
			print("  %.2f  %d  %d  %d" % [float(m[0]) / 1048576.0, m[1], m[2], m[3]])
		ok = absf(mem_growth) < 2.0 and obj_growth < 50 and node_growth <= RESTART_NODE_TOLERANCE and seeds.size() == mem.size()
		print("%s  P1-10 %d x Tod+Neustart ohne wachsenden Speicher (Δ %.2f MB, Δ %d Objekte, Δ %d Nodes, %d Seeds)" % [
			"PASS" if ok else "FAIL", it, mem_growth, obj_growth, node_growth, seeds.size()])
		get_tree().quit(0 if ok else 1)
		return
	RunState.set_meta(&"restart_iter", it + 1)
	alien.global_position = player.global_position + Vector3(0.6, 0.0, 0.0)
	alien.state_machine.transition_to(&"hunt", {"position": player.global_position})
	await frames(0.3)
	if not RunState.is_dead:
		print("FAIL  Alien hat den Spieler in Hunt nicht gefangen")
		get_tree().quit(1)
		return
	await frames(0.8)
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)


# --- Screenshot-Modus -------------------------------------------------------------

func _shot(path: String, pose: String) -> void:
	await frames(0.5)
	alien.ai_enabled = false
	var hud: Hud = main.hud
	match pose:
		"start":
			place_player(level.player_spawn, Vector3(1.0, 0.0, -0.4))
			alien.global_position = level.alien_spawn
		"corridor":
			place_player(cell(14, 12), Vector3(1.0, 0.0, 0.15))
			alien.global_position = cell(23, 12)
			alien.rotation.y = PI * 0.5
		"alien":
			place_player(cell(28, 24), Vector3(0.6, 0.0, 1.0))
			alien.global_position = cell(31, 28)
			alien.rotation.y = 0.6
		"debug":
			RunState.debug_view = true
			place_player(cell(16, 12), Vector3(1.0, 0.0, 0.0))
			alien.global_position = cell(24, 12)
			alien.ai_enabled = true
			alien.state_machine.transition_to(&"investigate", {"position": cell(28, 12)})
			alien.ai_enabled = false
			player.move_mode = Player.MoveMode.SPRINT
			player.call(&"_emit_step")
			StimulusBus.emit_sound(cell(10, 12), 0.3, null, false, "door")
		"locker":
			var spot: HidingSpot = null
			for n: Node in get_tree().get_nodes_in_group(&"hiding_spots"):
				if level.room_at((n as Node3D).global_position) == "ROOM_LAB":
					spot = n as HidingSpot
			place_player(spot.get_front_position(), -spot.get_facing())
			await frames(0.1)
			player.interact()
			alien.global_position = spot.get_front_position(3.0)
		"shaft":
			place_player(cell(22, 16), Vector3(1.0, 0.0, 0.0))
			alien.global_position = level.alien_spawn
		"at":
			var v: PackedStringArray = String(_args.get("at", "11,12,0,-1")).split(",")
			place_player(Vector3(float(v[0]), 0.0, float(v[1])), Vector3(float(v[2]), 0.0, float(v[3])))
			alien.global_position = level.alien_spawn
		"death":
			place_player(cell(10, 12), Vector3.RIGHT)
			alien.global_position = cell(11, 12)
			alien.catch_player()
	alien.stop_moving()
	var rig: CameraRig = main.camera_rig
	rig.snap_to_target()
	await frames(1.5)
	hud.show_hint(hud.hint_duration if pose == "start" else 0.0)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(path)
	print("Screenshot: ", path)
	get_tree().quit()


func _min_nodes(rows: Array) -> int:
	var lowest: int = 1 << 30
	for m: Array in rows:
		lowest = mini(lowest, int(m[2]))
	return lowest
