extends Node
## Automatische Prüfungen Phase 2 (Vertical Slice). Aufruf:
##   godot --headless --fixed-fps 60 --path . -- --test=p2
## Screenshot der Slice-Karte:
##   godot --path . -- --shot=bild.png [--room=ROOM_ENGINEERING] [--ui=doc|confirm|pause|end] [--fx=0..2]
##   Spielerfigur in einem Clip: --ui=player_close --anim=Walk@0.4
## FPS-Messung pro Raum (P2-15), Ergebnis auch in user://playtest/bench.csv:
##   godot --path . -- --bench [--quality=low|medium|high] [--resolution 1280x800]
## Main setzt `main` vor dem Einhängen (call down).

const SEEDS: Array[int] = [1111, 2222]
const ROOMS_EXPECTED: int = 11
const POWER_HOLD_EXTRA: float = 0.6
const VISIT_LIMIT_SECONDS: float = 120.0
const VISIT_DISTANCE: float = 12.0
## Hörweite-Messung: Schrittweite und Obergrenze.
const RANGE_STEP: float = 0.25
const RANGE_MAX: float = 16.0
## Demo-Ausbau: Mindestzahl gebauter Wandmodule und Möbel.
const DEMO_MIN_MODULES: int = 60
const DEMO_MIN_PROPS: int = 12
## Schritt-Test: Untergrund je Raum (Raumschlüssel -> FootstepSurface.id) und Messdauern.
const FOOTSTEP_EXPECTED: Dictionary = {"ROOM_TREATMENT": &"tile", "ROOM_ENGINEERING": &"plate",
	"ROOM_CORRIDOR_A": &"panel", "ROOM_POD_DECK": &"panel"}
const FOOTSTEP_SHAFT_ID: StringName = &"grate"
const FOOTSTEP_IDLE_SECONDS: float = 1.0
const FOOTSTEP_MOVE_SECONDS: float = 1.5
const FOOTSTEP_EPSILON: float = 0.001
## Hänger-Test: Prüfkapsel für Navmesh-Löcher (kleiner als die Alien-Kapsel r 0,42, weil die
## Rasterung an Türrahmen ein paar Zentimeter zulässt), Szenario-Dauer und erlaubter Stillstand.
const STUCK_PROBE_RADIUS: float = 0.3
const STUCK_PROBE_HEIGHT: float = 1.6
const STUCK_PROBE_LIFT: float = 0.05
const STUCK_FLOOR_NAV_MAX_Y: float = 1.0
const STUCK_BLOCKER_SIZE: Vector3 = Vector3(2.0, 2.0, 2.0)
const STUCK_SCENARIO_SECONDS: float = 14.0
const STUCK_FREE_RUN_SECONDS: float = 60.0
const STUCK_LONG_RUN_SECONDS: float = 600.0
const STUCK_MAX_STALL: float = 6.0
const STUCK_GOAL_DISTANCE: float = 2.0
const STUCK_STILL_STEP: float = 0.01
## Navmesh-Prüfung über viele Seeds (Möbel/Deko werden je Seed anders verteilt).
const STUCK_NAV_SEED_COUNT: int = 30
const STUCK_NAV_SEED_OFFSET: float = -50.0
## Spielerfigur: erlaubte Abweichung der Arm-Ruhepose von der Waagrechten (Anteil der Armlänge).
const ARM_TPOSE_TOLERANCE: float = 0.1
## Beine/Hände: erlaubte Abweichung der Knochenrichtung von der Ruhehaltung der Clips (Grad).
const SILHOUETTE_TOLERANCE_DEG: float = 3.0
## Erlaubter Unterschied Fußtempo des Clips zu Spielergeschwindigkeit (m/s).
const FOOT_SLIDE_TOLERANCE: float = 0.3
## Spielerfigur-Beine: Hüftgelenke gleich tief (m), Fußrichtung (Grad), Knöchel über der Sohle (m).
const LEG_SYMMETRY_TOLERANCE: float = 0.01
const FOOT_YAW_TOLERANCE_DEG: float = 12.0
const MIN_ANKLE_HEIGHT: float = 0.05
## Höchstes Abspieltempo des Geh-Clips beim normalen Gehen (darüber wirkt es gehetzt).
const WALK_MAX_SPEED_SCALE: float = 1.8

var main: Main
var player: Player
var alien: Alien
var level: SliceLevel
var escape: EscapeManager
var results: Array[String] = []
var failures: int = 0
## Hänger-Test: kleinster Abstand zum beobachteten Ziel im letzten _longest_stall().
var _stall_min_distance: float = INF
## Gezielte Auswahl (TestCatalog, --test=unit:…/impact:…); leer = volle Suite.
var _only: Array[String] = []


func _ready() -> void:
	# Nach dem Hauptmenü-Test startet das Spiel neu und legt einen zweiten Runner an; der bleibt still.
	if get_tree().root.has_meta(&"p2_runner_started"):
		return
	get_tree().root.set_meta(&"p2_runner_started", true)
	player = main.player
	alien = main.alien
	level = main.level as SliceLevel
	escape = main.escape_manager
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot.call_deferred(arg.get_slice("=", 1))
			return
		if arg == "--bench":
			_bench.call_deferred()
			return
		if arg == "--test=menu":
			_run_menu.call_deferred()
			return
		if arg == "--test=stuck":
			_run_stuck.call_deferred()
			return
	_run.call_deferred()


## Nur der Weg Pause -> Hauptmenü (auch mit Grafik startbar, für Absturz-Suche).
func _run_menu() -> void:
	await frames(1.0)
	await _test_back_to_menu()
	print("\n==== MENU: %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)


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
	player.is_dead = false
	RunState.is_dead = false
	main.death_screen.visible = false


func park_alien() -> void:
	reset_alien(level.room_center("ROOM_STORAGE_B"))
	alien.ai_enabled = false
	revive()


func _run() -> void:
	await frames(0.5)
	alien.ai_enabled = false
	LoreArchive.clear_for_tests()
	_only = TestCatalog.selected_functions("p2")
	if _want("_test_layout"):
		await _test_layout()
	if _want("_test_seed_distribution"):
		await _test_seed_distribution()
	if _want("_test_reachability"):
		await _test_reachability()
	if _want("_test_machine_noise"):
		await _test_machine_noise()
	if _want("_test_footsteps"):
		await _test_footsteps()
	if _want("_test_items"):
		await _test_items()
	if _want("_test_documents"):
		await _test_documents()
	if _want("_test_escape_and_power"):
		await _test_escape_and_power()
	if _want("_test_director"):
		await _test_director()
	if _want("_test_settings_and_menus"):
		await _test_settings_and_menus()
	if _want("_test_credits"):
		await _test_credits()
	if _want("_test_jumpscare"):
		await _test_jumpscare()
	if _want("_test_procedural_rig"):
		await _test_procedural_rig()
	if _want("_test_alien_unstuck"):
		await _test_alien_unstuck()
	if _want("_test_demo_pass"):
		await _test_demo_pass()
	# Muss zuletzt laufen: lädt das Hauptmenü und startet das Spiel neu.
	if _want("_test_back_to_menu"):
		await _test_back_to_menu()
	print("\n==== P2: %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)


# --- Demo-Ausbau: Level-Optik, Sounds, Spielerfigur, Lauscher-Stimme ---------------------

func _test_demo_pass() -> void:
	var stats: Dictionary = SliceDressing.last_stats
	check("DEMO Level: Kit-Wandverkleidung, Möbel und Bodenkram gebaut",
		int(stats.get("modules", 0)) >= DEMO_MIN_MODULES and int(stats.get("props", 0)) >= DEMO_MIN_PROPS
		and int(stats.get("clutter", 0)) > 0, str(stats))
	# Kein Möbelstück steht auf einem Item-Spawnpunkt.
	var dressing: Node = level.get_node_or_null(^"Dressing")
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var covered: Array[String] = []
	for sp: SpawnPoint in level.slice.get_spawn_points(SpawnPoint.Kind.ITEM):
		var q := PhysicsPointQueryParameters3D.new()
		q.position = sp.global_position + Vector3.UP * 0.3
		q.collision_mask = SliceDressing.PROP_LAYER
		for hit: Dictionary in space.intersect_point(q):
			var body: Node = hit["collider"] as Node
			if body != null and body.has_meta(&"dressing_prop"):
				covered.append(str(sp.global_position.snapped(Vector3.ONE * 0.1)))
	check("DEMO Möbel lassen Item-Spawnpunkte frei", covered.is_empty() and dressing != null, str(covered))
	var synthetic: Array[String] = []
	for key: StringName in Sfx.BANK:
		if not Sfx.is_recorded(key):
			synthetic.append(String(key))
	check("DEMO Sounds: Spieler- und Lauscher-Klänge aus Aufnahmen", synthetic.is_empty(), str(synthetic))
	# Eigene Modelle statt Platzhalter: Kryokammern niedrig (Sicht geht darüber, Weg nicht).
	var pods: Array[Node] = level.find_children("*", "CryoPod", true, false)
	var over: int = 0
	var blocked_low: int = 0
	for pod: Node in pods:
		var p: Vector3 = (pod as Node3D).global_position
		for h: float in [main.vision.ray_height, 0.5]:
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(-1.2, h, 0.0), p + Vector3(1.2, h, 0.0), VisionCone.VISION_MASK)
			var hit: bool = not space.intersect_ray(q).is_empty()
			if h > 0.5 and not hit:
				over += 1
			elif h <= 0.5 and hit:
				blocked_low += 1
	check("DEMO Kryokammern: Sicht geht darüber, Kollision bleibt", pods.size() == 3 and over == 3 and blocked_low == 3,
		"Kammern %d, frei auf Sichthöhe %d, unten blockiert %d" % [pods.size(), over, blocked_low])
	var machine_models: int = get_tree().get_nodes_in_group(&"machine_models").filter(func(n: Node) -> bool: return level.is_ancestor_of(n)).size()
	var strips: int = get_tree().get_nodes_in_group(&"machine_strips").filter(func(n: Node) -> bool: return level.is_ancestor_of(n)).size()
	check("DEMO Maschinen: Modelle statt Kisten", machine_models == 2 and strips == 0, "Modelle %d, Leisten %d" % [machine_models, strips])
	# Eigene Figur (die des Spielers liegt nach den Todes-Tests im Death-Clip fest).
	var avatar := PlayerAvatar.new()
	add_child(avatar)
	avatar.play_throw()
	check("DEMO Spielerfigur: Anzug, Rucksack, Wurf-Animation",
		avatar.model_instance.get_node_or_null(^"Backpack") != null and avatar.is_acting()
		and avatar.animation_player.current_animation == PlayerAvatar.CLIP_THROW)
	var sk: Skeleton3D = avatar.skeleton
	check("DEMO Spielerfigur: SpaceSuit retargetet (Profilknochen, Füße an den Unterschenkeln)",
		sk.name == &"GeneralSkeleton" and sk.find_bone("Hips") >= 0
		and sk.get_bone_parent(sk.find_bone("LeftFoot")) == sk.find_bone("LeftLowerLeg")
		and avatar.animation_player.get_animation(PlayerAvatar.CLIP_WALK).track_get_path(0).get_concatenated_names().begins_with("%GeneralSkeleton"))
	# Arme: Die Clips (UAL) haben eine T-Pose als Ruhepose; liegt die Ruhepose des Anzugs anders
	# (Arme hängend), drehen die Clips die Arme in den Rumpf. Silhouetten-Fix beim Import muss
	# die Arme waagrecht legen (Hand auf Schulterhöhe, seitlich).
	var arms_ok: bool = true
	var arm_info: String = ""
	for side: String in ["Left", "Right"]:
		var upper: Vector3 = sk.get_bone_global_rest(sk.find_bone(side + "UpperArm")).origin
		var hand: Vector3 = sk.get_bone_global_rest(sk.find_bone(side + "Hand")).origin
		var arm: Vector3 = hand - upper
		arms_ok = arms_ok and absf(arm.y) < ARM_TPOSE_TOLERANCE * arm.length() and absf(arm.x) > (1.0 - ARM_TPOSE_TOLERANCE) * arm.length()
		arm_info += "%s dy=%.3f len=%.3f " % [side, arm.y, arm.length()]
	check("DEMO Spielerfigur: Arme in T-Ruhepose (passend zu den Clips)", arms_ok, arm_info)
	# Beine/Hände: Die Ruhehaltung des Anzugs muss der des Animationsmodells folgen, sonst trägt jede
	# Pose die Abweichung mit (Unterschenkel schleift nach, Hand knickt ab).
	var source: Node = PlayerAvatar.ANIMATION_SCENE.instantiate()
	var src_sk: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var worst: float = 0.0
	var worst_bone: String = ""
	for bone_name: StringName in PlayerAvatar.SILHOUETTE_CHAIN:
		var child_name: String = String(PlayerAvatar.SILHOUETTE_CHAIN[bone_name])
		var mine: Vector3 = sk.get_bone_global_rest(sk.find_bone(child_name)).origin - sk.get_bone_global_rest(sk.find_bone(bone_name)).origin
		var theirs: Vector3 = src_sk.get_bone_global_rest(src_sk.find_bone(child_name)).origin - src_sk.get_bone_global_rest(src_sk.find_bone(bone_name)).origin
		var angle: float = rad_to_deg(mine.angle_to(theirs))
		if angle > worst:
			worst = angle
			worst_bone = bone_name
	source.free()
	check("DEMO Spielerfigur: Beine/Hände in der Ruhehaltung der Clips", worst < SILHOUETTE_TOLERANCE_DEG,
		"größte Abweichung %.1f° (%s)" % [worst, worst_bone])
	# Beine symmetrisch (Becken des Anzugs ist in der Ruhe verdreht), Füße zeigen nach vorn (der linke
	# stand ~65° nach außen), Fußgelenk auf Knöchelhöhe statt an der Ferse am Boden. Sonst schleift
	# ein Fuß beim Gehen.
	var scan: Dictionary = PlayerAvatar._scan_rest(sk)
	var leg_info: String = ""
	var legs_ok: bool = true
	var hip_dz: float = absf(sk.get_bone_global_rest(sk.find_bone("LeftUpperLeg")).origin.z - sk.get_bone_global_rest(sk.find_bone("RightUpperLeg")).origin.z)
	legs_ok = hip_dz < LEG_SYMMETRY_TOLERANCE
	leg_info += "Hüfte dz=%.3f " % hip_dz
	for foot_name: String in ["LeftFoot", "RightFoot"]:
		var foot: int = sk.find_bone(foot_name)
		var ankle: Vector3 = sk.get_bone_global_rest(foot).origin
		var toe_dir: Vector3 = (scan["centroids"][foot] as Vector3) - ankle
		var yaw: float = rad_to_deg(atan2(toe_dir.x, toe_dir.z))
		var ankle_h: float = ankle.y - float(scan["low"])
		legs_ok = legs_ok and absf(yaw) < FOOT_YAW_TOLERANCE_DEG and ankle_h > MIN_ANKLE_HEIGHT
		leg_info += "%s %.0f° Knöchel %.2f m " % [foot_name, yaw, ankle_h]
	check("DEMO Spielerfigur: Beine symmetrisch, Füße nach vorn, Knöchel über dem Boden", legs_ok, leg_info)
	# Gehen ist ein Geh-Clip (kein Joggen) mit natürlicher Kadenz.
	avatar._action_left = 0.0
	avatar.set_locomotion(player.walk_speed, false, false, false)
	check("DEMO Spielerfigur: normales Gehen zeigt den Geh-Clip",
		avatar.animation_player.current_animation == PlayerAvatar.CLIP_WALK and avatar.animation_player.speed_scale <= WALK_MAX_SPEED_SCALE,
		"%s x%.2f" % [avatar.animation_player.current_animation, avatar.animation_player.speed_scale])
	# Füße rutschen nicht: Clip-Tempo passt zur Spielergeschwindigkeit (keine Kappung).
	var slide_info: String = ""
	var slide_ok: bool = true
	for gait: Array in [[player.sneak_speed, true, false], [player.walk_speed, false, false], [player.sprint_speed, false, true]]:
		avatar._action_left = 0.0
		avatar.set_locomotion(gait[0], gait[1], gait[2], false)
		var clip: StringName = StringName(avatar.animation_player.current_animation)
		var nominal: float = {PlayerAvatar.CLIP_SNEAK: avatar.sneak_clip_speed, PlayerAvatar.CLIP_WALK: avatar.walk_clip_speed,
			PlayerAvatar.CLIP_SPRINT: avatar.sprint_clip_speed}.get(clip, 0.0)
		var foot_speed: float = nominal * avatar.animation_player.speed_scale
		slide_ok = slide_ok and absf(foot_speed - gait[0]) < FOOT_SLIDE_TOLERANCE
		slide_info += "%s %.1f->%.1f " % [clip, gait[0], foot_speed]
	check("DEMO Spielerfigur: Clip-Tempo passt zur Geschwindigkeit (Füße rutschen nicht)", slide_ok, slide_info)
	# Wurf: Hand gerade statt abgeknickter Zauber-Handfläche (eine feste Drehung auf dem Handgelenk).
	var throw_anim: Animation = avatar.animation_player.get_animation(PlayerAvatar.CLIP_THROW)
	var wrist: int = throw_anim.find_track(NodePath("%GeneralSkeleton:RightHand"), Animation.TYPE_ROTATION_3D)
	check("DEMO Spielerfigur: Wurf mit gerader Hand", wrist >= 0 and throw_anim.track_get_key_count(wrist) == 1)
	avatar.play_throw()
	# Blickrichtung: Schaut die Figur wie der Player-Knoten nach -Z, liegt ihre linke Schulter
	# bei -X (Händigkeit, unabhängig von Rig-Details); der Rucksack sitzt hinter der Brust (+Z).
	var to_avatar: Transform3D = avatar.global_transform.affine_inverse() * sk.global_transform
	var left: Vector3 = to_avatar * sk.get_bone_global_rest(sk.find_bone("LeftShoulder")).origin
	var right: Vector3 = to_avatar * sk.get_bone_global_rest(sk.find_bone("RightShoulder")).origin
	var chest: Vector3 = to_avatar * sk.get_bone_global_rest(sk.find_bone("UpperChest")).origin
	var pack: Vector3 = (avatar.global_transform.affine_inverse() * avatar.model_instance.get_node(^"Backpack").global_transform).origin
	check("DEMO Spielerfigur: blickt nach vorn (-Z), Rucksack hinten",
		left.x < right.x and pack.z > chest.z, "Schultern links x=%.2f rechts x=%.2f, Rucksack dz=%.2f" % [left.x, right.x, pack.z - chest.z])
	await frames(0.6)
	check("DEMO Spielerfigur: nach dem Wurf wieder Fortbewegung", not avatar.is_acting())
	avatar.queue_free()
	revive()
	place_player(level.room_walk_point("ROOM_CRYO"), Vector3.RIGHT)
	reset_alien(player.global_position + Vector3(4.0, 0.0, 0.0))
	alien.ai_enabled = true
	alien.state_machine.transition_to(&"hunt", {"position": player.global_position})
	var voice: AudioStreamPlayer3D = alien.get_node(^"VoiceAudio") as AudioStreamPlayer3D
	check("DEMO Lauscher schreit beim Wechsel in die Jagd", voice.playing and voice.stream == Sfx.hunt_scream())
	alien.ai_enabled = false
	park_alien()


# --- Pause -> Hauptmenü (Absturz-Regression) ----------------------------------------

func _test_back_to_menu() -> void:
	# Der Runner hängt am Spiel; vor dem Szenenwechsel an die Wurzel umhängen, damit er weiterläuft.
	var tree: SceneTree = get_tree()
	reparent(tree.root)
	revive()
	var loaded: Array[String] = []
	tree.scene_changed.connect(func() -> void: loaded.append(tree.current_scene.scene_file_path if tree.current_scene != null else ""))
	main.pause_menu.open()
	await tree.process_frame
	alien.ai_enabled = true
	main.pause_menu.get_node("%MainMenuButton").pressed.emit()
	# Altes Spiel hängt jetzt außerhalb des Baums; der Director darf nicht mehr darauf zugreifen.
	check("Pause -> Hauptmenü: Director ruht, solange das alte Spiel abgehängt ist", not Director._is_active())
	# Im Testmodus springt das Hauptmenü gleich wieder ins Spiel; beides muss heil durchlaufen.
	for i: int in 120:
		await tree.process_frame
	check("Pause: Hauptmenü lädt ohne Absturz, Spiel startet erneut", loaded.size() >= 2 and loaded[0] == PauseMenu.MAIN_MENU_SCENE and tree.current_scene != null and not tree.paused,
		str(loaded))


# --- P2-03 ---------------------------------------------------------------------

func _test_layout() -> void:
	var keys: Array[String] = level.get_room_keys()
	check("P2-03 Module angedockt, alle Räume da", keys.size() == ROOMS_EXPECTED, str(keys))
	var closure_ok: bool = level.slice.check_closure("shaft:vent_south = corridor_b:vent_north")
	check("P2-03 Schacht schließt an beide Korridore an", closure_ok)
	# Drehung: ein Modul in allen 4 Lagen andocken, der Andockpunkt bleibt deckungsgleich.
	var all_turns: bool = true
	var shaft: RoomModule = level.slice.find_module(&"shaft")
	for t: int in 4:
		var size: Vector2i = shaft.get_size()
		var p: Vector2 = SliceLayout.rotate_point(Vector2(1.5, 0.5), t, size)
		var back: Vector2 = SliceLayout.rotate_point(p, (4 - t) % 4, size if t % 2 == 0 else Vector2i(size.y, size.x))
		all_turns = all_turns and back.is_equal_approx(Vector2(1.5, 0.5))
	check("P2-03 Drehen in 90°-Schritten ist umkehrbar (Generator Phase 3)", all_turns)
	check("P2-07 Kapseldeck startet ohne Strom", not PowerGrid.is_powered(&"pod_deck") and PowerGrid.is_powered(&"engineering"))


## Baut die Karte mit zwei Seeds je zweimal und vergleicht die Item-Positionen.
func _test_seed_distribution() -> void:
	var saved: int = RunState.run_seed
	var runs: Array[String] = []
	for s: int in [SEEDS[0], SEEDS[1], SEEDS[0]]:
		RunState.start_run(s)
		var copy: SliceLevel = main.slice_level_scene.instantiate() as SliceLevel
		copy.position = Vector3(0.0, -50.0, 0.0)
		add_child(copy)
		await get_tree().physics_frame
		var parts: PackedStringArray = PackedStringArray()
		for id: Variant in copy.item_positions:
			for p: Vector3 in copy.item_positions[id]:
				parts.append("%s@%.1f,%.1f" % [id, p.x, p.z])
		parts.sort()
		runs.append(",".join(parts))
		copy.queue_free()
		await get_tree().physics_frame
	RunState.start_run(saved)
	PowerGrid.reset(level.slice.get_start_power())
	check("P2-03 Gleicher Seed = gleiche Item-Positionen", runs[0] == runs[2] and runs[0] != "")
	check("P2-03 Anderer Seed = andere Item-Positionen", runs[0] != runs[1])
	var keycard_ok: bool = true
	for p: Vector3 in level.item_positions.get(&"keycard", []):
		keycard_ok = keycard_ok and level.room_at(p) != "ROOM_OFFICE"
	check("P2-03 Quest-Items nie hinter verschlossener Tür", keycard_ok)


# --- P2-06 ---------------------------------------------------------------------

func _test_reachability() -> void:
	var map: RID = alien.get_world_3d().navigation_map
	var start: Vector3 = NavigationServer3D.map_get_closest_point(map, level.player_spawn)
	var missing: Array[String] = []
	for key: String in level.get_room_keys():
		if key == "ROOM_OFFICE":
			continue   # verschlossen: erst mit Keycard (eigener Test)
		var goal: Vector3 = NavigationServer3D.map_get_closest_point(map, level.room_walk_point(key))
		var path: PackedVector3Array = NavigationServer3D.map_get_path(map, start, goal, true)
		if path.is_empty() or path[path.size() - 1].distance_to(goal) > 0.5:
			missing.append("%s (Ziel %s, Ende %s)" % [key, goal.snapped(Vector3.ONE * 0.1), path[path.size() - 1].snapped(Vector3.ONE * 0.1) if not path.is_empty() else Vector3.ZERO])
	check("P2-06 Jeder Raum erreichbar", missing.is_empty(), str(missing))
	var shaft: Vector3 = level.get_shaft_center()
	var nearest: Vector3 = NavigationServer3D.map_get_closest_point(map, shaft)
	check("P2-06 Schacht für das Alien gesperrt (kein Navmesh)", Vector2(nearest.x - shaft.x, nearest.z - shaft.z).length() > 0.6,
		"%.2f m" % Vector2(nearest.x - shaft.x, nearest.z - shaft.z).length())
	var office: Vector3 = NavigationServer3D.map_get_closest_point(map, level.room_center("ROOM_OFFICE"))
	var path_office: PackedVector3Array = NavigationServer3D.map_get_path(map, start, office, true)
	var office_reached: bool = not path_office.is_empty() and level.room_at(path_office[path_office.size() - 1]) == "ROOM_OFFICE"
	check("P2-06 Büro ist verschlossen (auch für das Alien)", not office_reached)


# --- P2-05 ---------------------------------------------------------------------

func _detection_range(base: Vector3, dir: Vector3) -> float:
	alien.ai_enabled = true
	var best: float = 0.0
	var d: float = 1.0
	while d <= RANGE_MAX:
		reset_alien(base)
		place_player(base + dir * d, dir)
		await get_tree().physics_frame
		player.move_mode = Player.MoveMode.WALK
		player.call(&"_emit_step")
		await get_tree().physics_frame
		if alien.current_state_name() == &"hunt":
			best = d
		d += RANGE_STEP
	alien.ai_enabled = false
	return best


func _test_machine_noise() -> void:
	var hall: Rect2i = level.layout.rooms["ROOM_ENGINEERING"] as Rect2i
	# Unterer Gang der Halle (unter den Maschinen), Alien am Westende.
	var hall_base: Vector3 = level.cell_to_world(Vector2i(hall.position.x + 1, hall.end.y - 3))
	var corridor: Rect2i = level.layout.rooms["ROOM_CORRIDOR_B"] as Rect2i
	var corr_base: Vector3 = level.cell_to_world(Vector2i(corridor.position.x + 2, corridor.position.y + 1))
	var in_hall: float = await _detection_range(hall_base, Vector3.RIGHT)
	var in_corridor: float = await _detection_range(corr_base, Vector3.RIGHT)
	check("P2-05 Gehen in der Maschinenhalle später gehört als im Korridor", in_hall > 0.0 and in_hall < in_corridor * 0.8,
		"Halle %.2f m, Korridor %.2f m" % [in_hall, in_corridor])
	park_alien()


# --- Schrittgeräusche je Untergrund ----------------------------------------------

## Zählt Schritt-Reize (Label `label`) des Spielers, während `action` gehalten wird.
func _count_steps(action: String, seconds: float, label: String) -> int:
	var count: Array[int] = [0]
	var cb: Callable = func(st: Stimulus) -> void:
		if st.label == label:
			count[0] += 1
	StimulusBus.stimulus_emitted.connect(cb)
	if action != "":
		Input.action_press(action)
	await frames(seconds)
	if action != "":
		Input.action_release(action)
	StimulusBus.stimulus_emitted.disconnect(cb)
	return count[0]


func _test_footsteps() -> void:
	park_alien()
	var wrong: Array[String] = []
	for key: String in FOOTSTEP_EXPECTED:
		var s: FootstepSurface = level.get_floor_surface(level.room_walk_point(key))
		var got: StringName = s.id if s != null else &""
		if got != FOOTSTEP_EXPECTED[key]:
			wrong.append("%s=%s" % [key, got])
	var grate: FootstepSurface = level.get_floor_surface(level.get_shaft_center())
	if grate == null or grate.id != FOOTSTEP_SHAFT_ID:
		wrong.append("SHAFT=%s" % (grate.id if grate != null else &""))
	check("STEP Untergrund je Raum/Schacht (Fliesen, Riffelblech, Bodenplatten, Gitter)", wrong.is_empty(), str(wrong))
	if grate == null:
		return
	# Klang und Reiz je Untergrund und Gangart (einzelne Schritte direkt ausgelöst).
	var heard: Array[Stimulus] = []
	var cb: Callable = func(st: Stimulus) -> void: heard.append(st)
	var audio: AudioStreamPlayer3D = player.get_node(^"StepAudio") as AudioStreamPlayer3D
	var tile: FootstepSurface = level.get_floor_surface(level.room_walk_point("ROOM_TREATMENT"))
	StimulusBus.stimulus_emitted.connect(cb)
	place_player(level.room_walk_point("ROOM_TREATMENT"), Vector3.RIGHT)
	await get_tree().physics_frame
	player.move_mode = Player.MoveMode.WALK
	player.call(&"_emit_step")
	var tile_stream: AudioStream = audio.stream
	place_player(level.get_shaft_center(), Vector3.RIGHT)
	await get_tree().physics_frame
	player.move_mode = Player.MoveMode.SNEAK
	player.call(&"_emit_step")
	var grate_stream: AudioStream = audio.stream
	StimulusBus.stimulus_emitted.disconnect(cb)
	check("STEP Klang je Untergrund und Gangart (Fliesen gehen, Gitter schleichen)",
		tile_stream == Sfx.get_sound(tile.step_sound) and grate_stream == Sfx.get_sound(grate.sneak_sound)
		and tile_stream != grate_stream)
	var ok_strength: bool = heard.size() == 2 \
		and absf(heard[0].strength - player.walk_noise * tile.noise_factor) < FOOTSTEP_EPSILON \
		and absf(heard[1].strength - player.sneak_noise * grate.noise_factor) < FOOTSTEP_EPSILON
	check("STEP Reiz für den Lauscher = Gangart × Untergrund", ok_strength,
		str(heard.map(func(st: Stimulus) -> String: return "%s=%.3f" % [st.label, st.strength])))
	# Takt: kein Schritt im Stand, beim Laufen Schritte; Sprinten schneller als Schleichen.
	var corridor: Rect2i = level.layout.rooms["ROOM_CORRIDOR_B"] as Rect2i
	var start: Vector3 = level.cell_to_world(Vector2i(corridor.position.x + 1, corridor.position.y + 1))
	place_player(start, Vector3.RIGHT)
	var idle: int = await _count_steps("", FOOTSTEP_IDLE_SECONDS, "step_walk")
	player.sneak_toggled = true
	var sneak: int = await _count_steps("move_right", FOOTSTEP_MOVE_SECONDS, "step_sneak")
	player.sneak_toggled = false
	place_player(start, Vector3.RIGHT)
	await frames(0.2)
	Input.action_press("sprint")
	player.stamina = player.max_stamina
	var sprint: int = await _count_steps("move_right", FOOTSTEP_MOVE_SECONDS, "step_sprint")
	Input.action_release("sprint")
	check("STEP Takt: kein Schritt im Stand, Sprinten öfter als Schleichen", idle == 0 and sneak > 0 and sprint > sneak,
		"Stand %d, Schleichen %d, Sprinten %d" % [idle, sneak, sprint])
	place_player(start, Vector3.RIGHT)
	park_alien()


# --- P2-08 ---------------------------------------------------------------------

func _pickup(id: StringName) -> bool:
	var it: Interactable = null
	for node: Node in get_tree().get_nodes_in_group(&"interactables"):
		var pickup: ItemPickup = node as ItemPickup
		if pickup != null and pickup.item != null and pickup.item.id == id:
			it = pickup
			break
	if it == null:
		return false
	place_player(it.global_position + Vector3(0.6, 0.0, 0.0), Vector3.LEFT)
	await get_tree().physics_frame
	player.request_interact(it.interactable_id)
	await get_tree().physics_frame
	return player.inventory.has_item(id)


func _test_items() -> void:
	park_alien()
	var got: Array[String] = []
	for id: StringName in [&"radio", &"bottle", &"battery", &"fuse", &"tool", &"keycard"]:
		if await _pickup(id):
			got.append(String(id))
	# Vier Schnellslots: Taschenlampe, Radio, Flasche, Batterie -> voll.
	var full_before: bool = not player.inventory.add_item(load("res://resources/items/medkit.tres") as ItemData)
	check("P2-08 Vier Schnellslots, dann voll", full_before)
	player.battery = 10.0
	player.request_use_item(player.inventory.find_slot(&"battery"))
	check("P2-08 Batterie lädt die Taschenlampe (und wird verbraucht)", is_equal_approx(player.battery, player.battery_seconds)
		and not player.inventory.has_item(&"battery"))
	if await _pickup(&"medkit"):
		got.append("medkit")
	check("P2-08 Alle Items aufhebbar", got.size() == 7, "%s %s" % [got, level.item_positions.keys()])
	check("P2-08 Quest-Items in der Quest-Tasche, nicht in Slots", player.inventory.quest_items.size() == 3
		and player.inventory.find_slot(&"fuse") < 0, str(player.inventory.quest_items.size()))
	check("P2-08 Taschenlampe ist Start-Item", player.inventory.has_item(&"flashlight"))
	# Medkit: Anwendung dauert, danach volle Ausdauer.
	player.stamina = 5.0
	player.exhausted = true
	player.request_use_item(player.inventory.find_slot(&"medkit"))
	var during: bool = player.is_busy()
	await frames(3.3)
	check("P2-08 Medkit: Anwendung dauert, dann Ausdauer voll", during and not player.exhausted and player.stamina > 90.0,
		"busy=%s stamina=%.0f" % [during, player.stamina])
	# Werfen (Flasche) und Ablegen (Radio).
	var bottles: int = player.inventory.count_of(&"bottle")
	player.aim_point = player.global_position + Vector3(4.0, 0.0, 0.0)
	player.request_throw_item(player.inventory.find_slot(&"bottle"))
	await frames(1.0)
	check("P2-08 Flasche werfen", player.inventory.count_of(&"bottle") == bottles - 1)
	var radio_slot: int = player.inventory.find_slot(&"radio")
	player.request_drop_item(radio_slot)
	await get_tree().physics_frame
	var dropped: bool = not player.inventory.has_item(&"radio")
	await _pickup(&"radio")
	check("P2-08 Ablegen und wieder aufheben", dropped and player.inventory.has_item(&"radio"))
	# Keycard-Tür zum Büro.
	var door: Door = null
	for node: Node in get_tree().get_nodes_in_group(&"doors"):
		var d: Door = node as Door
		if d.required_item == &"keycard":
			door = d
	var had_lock: bool = door != null and door.is_locked()
	place_player(door.global_position + Vector3(0.0, 0.0, -0.9), Vector3.BACK)
	await get_tree().physics_frame
	player.request_interact(door.interactable_id)
	await frames(0.5)
	check("P2-08 Keycard öffnet das Büro", had_lock and not door.is_locked() and door.is_open)


# --- P2-09 ---------------------------------------------------------------------

func _test_documents() -> void:
	var opened: Array[StringName] = []
	var cb: Callable = func(doc: LoreDocument) -> void: opened.append(doc.id)
	player.document_opened.connect(cb)
	var pickup: DocumentPickup = Interactable.find_by_id(get_tree(), &"doc_crew_mila") as DocumentPickup
	place_player(pickup.global_position + Vector3(0.5, 0.0, 0.0), Vector3.LEFT)
	await get_tree().physics_frame
	player.request_interact(pickup.interactable_id)
	await get_tree().physics_frame
	player.document_opened.disconnect(cb)
	check("P2-09 Dokument lesen öffnet die Ansicht", opened.has(&"crew_mila"))
	check("P2-09 Lesen pausiert das Spiel nicht", not get_tree().paused)
	check("P2-09 HUD zeigt das Dokument (nicht pausierend)", main.hud.document_open and main.hud.get_node(^"%DocText").text != "")
	main.hud.close_document()
	# „Tod und Neustart": neuer Run (Run-Liste leer), Archiv bleibt.
	RunState.start_run(RunState.run_seed + 1)
	RunState.steps_total = escape.route.steps.size()   # im Spiel setzt das EscapeManager.setup nach dem Laden
	check("P2-09 Gelesenes Dokument bleibt im Archiv nach Neustart", LoreArchive.is_read(&"crew_mila") and not RunState.has_read_document(&"crew_mila"))
	check("P2-09 8 Dokumente im Slice (3 Story, 2 Lauscher, 2 Flucht, 1 Crew)", _doc_mix() == [3, 2, 2, 1], str(_doc_mix()))
	var startcode: Vector3 = level.document_positions.get(&"escape_startcode", Vector3.ZERO) as Vector3
	check("P2-09 Startcode liegt im Büro", level.room_at(startcode) == "ROOM_OFFICE")


func _doc_mix() -> Array[int]:
	var mix: Array[int] = [0, 0, 0, 0]
	for doc: LoreDocument in level.spawn_documents:
		mix[doc.type] += 1
	return mix


# --- P2-07 / P2-10 -------------------------------------------------------------

func _use_target(id: StringName, confirm: bool) -> void:
	var target: Interactable = Interactable.find_by_id(get_tree(), id)
	var p: Vector3 = target.get_interaction_position()
	var to_room: Vector3 = (level.room_center(level.room_at(p)) - p).normalized()
	place_player(p + to_room * 1.2, -to_room)
	await get_tree().physics_frame
	Input.action_press(&"interact")
	player.request_interact(id)
	if confirm:
		main.hud.answer_confirmation(true)
	var hold: float = target.get_hold_time(player)
	await frames(hold + POWER_HOLD_EXTRA)
	Input.action_release(&"interact")
	await get_tree().physics_frame


func _test_escape_and_power() -> void:
	check("P2-10 Fluchtweg escape_pod mit 4 Schritten", escape.route.steps.size() == 4)
	# Reparatur vor Strom/Code: nicht möglich.
	await _use_target(&"escape_pod", false)
	check("P2-10 Reparatur außer der Reihe nicht möglich", escape.current_step == 0)
	# Strom umleiten: Alien in Engineering reagiert auf das Hochfahren.
	var lights_before: int = _visible_room_lights("ROOM_POD_DECK")
	var listen_spot: Vector3 = level.room_center("ROOM_ENGINEERING") + Vector3(0.0, 0.0, -6.0)
	reset_alien(listen_spot)
	alien.ai_enabled = true
	# Das Alien soll beim Hochfahren in Engineering stehen, nicht während der 5 s Halten
	# weg-patrouillieren (sonst hängt das Ergebnis vom Seed ab): bis zum Reiz festhalten.
	var hold_alien: Callable = func() -> void:
		if alien.current_state_name() == &"patrol":
			alien.global_position = listen_spot
			alien.stop_moving()
	get_tree().physics_frame.connect(hold_alien)
	var heard: Array[String] = []
	var cb: Callable = func(s: Stimulus) -> void: heard.append("%s=%.2f" % [s.label, s.strength])
	StimulusBus.stimulus_emitted.connect(cb)
	var confirm_asked: Array[bool] = [false]
	var cb2: Callable = func(_t: Interactable) -> void: confirm_asked[0] = true
	player.confirmation_requested.connect(cb2)
	await _use_target(&"power_console", true)
	get_tree().physics_frame.disconnect(hold_alien)
	await frames(0.2)
	StimulusBus.stimulus_emitted.disconnect(cb)
	player.confirmation_requested.disconnect(cb2)
	var alien_state: StringName = alien.current_state_name()
	if alien_state == &"patrol":
		print("  (Hinweis: Alien-Verlauf %s, zuletzt gehört %s)" % [alien.state_machine.history, alien.last_heard])
	alien.ai_enabled = false
	check("P2-10 Lauter Schritt fragt nach", confirm_asked[0])
	check("P2-07 Strom umgeleitet: Kapseldeck hat Strom, Licht an", PowerGrid.is_powered(&"pod_deck")
		and _visible_room_lights("ROOM_POD_DECK") > lights_before, "%d -> %d" % [lights_before, _visible_room_lights("ROOM_POD_DECK")])
	check("P2-07 Hochfahren ist laut (SOUND 0,8) und der Lauscher reagiert", heard.has("power_up=0.80") and alien_state != &"patrol",
		"%s, Alien %s, Verlauf %s, Abstand %.1f m, Wände %d" % [str(heard), alien_state, alien.state_machine.history, alien.global_position.distance_to(Interactable.find_by_id(get_tree(), &"power_console").global_position), StimulusBus.count_walls(alien.get_world_3d(), alien.global_position, Interactable.find_by_id(get_tree(), &"power_console").global_position)])
	check("P2-10 Schritt 1 (Strom) erfüllt", escape.current_step == 1)
	park_alien()
	revive()
	# Schritt 2: Startcode lesen.
	var code_doc: DocumentPickup = Interactable.find_by_id(get_tree(), &"doc_escape_startcode") as DocumentPickup
	place_player(code_doc.global_position + Vector3(0.5, 0.0, 0.0), Vector3.LEFT)
	await get_tree().physics_frame
	player.request_interact(code_doc.interactable_id)
	await get_tree().physics_frame
	check("P2-10 Schritt 2 (Startcode) erfüllt", escape.current_step == 2)
	check("P2-10 Startcode steht im Dokument", escape.format_document_text(tr(code_doc.document.text)).contains(str(escape.launch_code)))
	# Schritt 3: Kapsel reparieren. Sicherung + Werkzeug sind seit dem Item-Test im Inventar;
	# läuft der Test einzeln, hier holen (eigene Vorbedingung).
	for id: StringName in [&"fuse", &"tool"]:
		if not player.inventory.has_item(id):
			await _pickup(id)
	await _use_target(&"escape_pod", false)
	check("P2-10 Schritt 3 (Reparatur) erfüllt, Sicherung verbraucht", escape.current_step == 3 and not player.inventory.has_item(&"fuse"))
	# Schritt 4: Start mit Countdown, im Kapseldeck überleben.
	# Der Fragebogen ist im öffentlichen Build aus; für P2-16 hier einschalten.
	main.questionnaire.enabled = true
	await _use_target(&"pod_console", true)
	var counting: bool = escape.countdown_left > 0.0
	check("P2-10 Start: Countdown 60 s läuft", counting and escape.countdown_left > 55.0, "%.1f" % escape.countdown_left)
	check("P2-10 Fortschritt am Terminal sichtbar", escape.get_progress_text().contains("[x]"))
	escape.countdown_left = 0.5   # Test: Wartezeit abkürzen
	place_player(level.room_center("ROOM_POD_DECK"), Vector3.LEFT)
	await frames(1.0)
	check("P2-10 Überlebt -> Flucht geschafft", RunState.escaped and escape.completed)
	var info: String = (main.death_screen.get_node(^"%Info") as Label).text
	check("P2-14 Run-Ende-Bildschirm (Sieg) mit Statistik", main.death_screen.visible and info.contains("4 / 4") and info.contains(RunState.alien_name), info.replace("\n", " | "))
	await get_tree().process_frame
	check("P2-16 Fragebogen erscheint am Run-Ende", main.questionnaire.visible)
	var log_path: String = main.playtest_log.get_file_path()
	DirAccess.remove_absolute(log_path)
	main.player.inventory.item_used.emit(load("res://resources/items/bottle.tres") as ItemData, &"throw")
	main.questionnaire.answer(4, 3, "Test, mit Komma")
	main.questionnaire.enabled = false
	var lines: PackedStringArray = FileAccess.get_file_as_string(log_path).strip_edges().split("\n")
	var last: String = lines[lines.size() - 1] if lines.size() > 1 else ""
	check("P2-16 Playtest-CSV: Ergebnis, Schrittzeiten, Items, Antworten", lines.size() == 2 and last.contains(",escape,") and last.contains("bottle:") and last.contains(",4,3,") and last.split(",")[7].count(";") == 3, last)
	main.death_screen.visible = false
	RunState.escaped = false


func _visible_room_lights(key: String) -> int:
	var n: int = 0
	for light: OmniLight3D in level.get("_room_power_lights").get(key, []):
		if light.visible:
			n += 1
	return n


# --- P2-11 ---------------------------------------------------------------------

func _test_director() -> void:
	RunState.escaped = false
	# Spieler versteckt sich im Spind, Alien weit weg und ruhig.
	var spot: HidingSpot = null
	for node: Node in get_tree().get_nodes_in_group(&"interactables"):
		if node is HidingSpot and level.room_at((node as HidingSpot).global_position) == "ROOM_CRYO":
			spot = node as HidingSpot
	place_player(spot.get_front_position(0.9), Vector3.FORWARD)
	await get_tree().physics_frame
	player.request_interact(spot.interactable_id)
	await get_tree().physics_frame
	reset_alien(level.room_center("ROOM_POD_DECK"))
	alien.ai_enabled = true
	Director.setup(player, alien, level)
	var visited_at: float = -1.0
	var phases: Array[String] = []
	var t: float = 0.0
	while t < VISIT_LIMIT_SECONDS and visited_at < 0.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if phases.is_empty() or phases[-1] != Director.phase_name():
			phases.append(Director.phase_name())
		if alien.flat_distance_to(player.global_position) < VISIT_DISTANCE:
			visited_at = t
	alien.ai_enabled = false
	check("P2-11 Wer sich nur versteckt, bekommt binnen 2 min Besuch", visited_at > 0.0, "nach %.0f s, Phasen %s" % [visited_at, str(phases)])
	# Niedrige Spannung länger als 90 s -> Zielgebiet nahe beim Spieler, nie die genaue Position.
	reset_alien(level.room_walk_point("ROOM_POD_DECK"))
	alien.ai_enabled = true
	Director.setup(player, alien, level)
	var targets: Array[Vector3] = []
	var cb: Callable = func(kind: StringName, target: Vector3) -> void:
		if kind == Director.HINT_NEAR:
			targets.append(target)
	Director.hint_sent.connect(cb)
	Director.low_time = Director.low_hold - 0.1
	await frames(0.6)
	Director.hint_sent.disconnect(cb)
	var dist: float = targets[0].distance_to(player.global_position) if not targets.is_empty() else -1.0
	check("P2-11 Ruhe -> Zielgebiet nahe beim Spieler, nie die genaue Position", dist >= Director.near_radius_min * 0.5
		and dist <= Director.near_radius_max + 1.0 and alien.current_state_name() == &"investigate", "%.1f m, %s" % [dist, alien.current_state_name()])
	# Hohe Spannung länger als 60 s -> Atempause (Ziel weit weg).
	alien.ai_enabled = true
	Director.setup(player, alien, level)
	Director.tension = 100.0
	Director.high_time = Director.high_hold - 0.1
	await frames(0.6)
	check("P2-11 Hohe Spannung -> Atempause (Alien weit weg geschickt)", Director.phase == Director.Phase.RELIEF and Director.last_hint == Director.HINT_FAR, Director.phase_name())


# --- P2-02 / P2-14 -------------------------------------------------------------

func _test_settings_and_menus() -> void:
	var env: Environment = (main.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	var old_quality: GameSettings.Quality = GameSettings.quality
	var old_brightness: float = GameSettings.brightness
	GameSettings.set_quality(GameSettings.Quality.LOW)
	await get_tree().process_frame
	var vp: Viewport = get_viewport()
	check("P2-02 Grafikstufe Niedrig zur Laufzeit: kein SSAO, FSR, weniger Nebel",
		not env.ssao_enabled and vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR and env.volumetric_fog_density < 0.012,
		"ssao=%s scale=%.2f fog=%.4f" % [env.ssao_enabled, vp.scaling_3d_scale, env.volumetric_fog_density])
	GameSettings.set_quality(GameSettings.Quality.HIGH)
	await get_tree().process_frame
	check("P2-02 Grafikstufe Hoch zur Laufzeit: SSAO, volle Auflösung", env.ssao_enabled and is_equal_approx(vp.scaling_3d_scale, 1.0))
	GameSettings.set_brightness(1.4)
	check("P2-14 Helligkeit wirkt auf die Belichtung", is_equal_approx(env.tonemap_exposure, 1.4))
	GameSettings.set_brightness(old_brightness)
	GameSettings.set_quality(old_quality)
	# Pausenmenü: pausiert, Fortsetzen hebt die Pause auf.
	revive()
	main.pause_menu.open()
	var paused: bool = get_tree().paused
	main.pause_menu.close()
	check("P2-14 Pausenmenü pausiert und setzt fort", paused and not get_tree().paused)
	check("P2-08 Tastenhinweis gerätespezifisch", GameSettings.key_label(&"interact") == "[E]")


# --- Screenshot-Modus ----------------------------------------------------------

func _shot(path: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var room: String = "ROOM_CRYO"
	var ui: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--room="):
			room = arg.get_slice("=", 1)
		elif arg.begins_with("--ui="):
			ui = arg.get_slice("=", 1)
		elif arg.begins_with("--quality="):
			GameSettings.set_quality(int(QUALITY_ARGS.get(arg.get_slice("=", 1), 0)) as GameSettings.Quality)
		elif arg == "--power=off":
			PowerGrid.set_powered(&"pod_deck", false)
		elif arg.begins_with("--fx="):
			# Alle Post-FX-Regler auf einen Wert (0 = aus, 1 = 100 %, 2 = 200 %), ohne zu speichern.
			var fx_value: float = float(arg.get_slice("=", 1))
			GameSettings.effect_grain = fx_value
			GameSettings.effect_aberration = fx_value
			GameSettings.effect_vignette = fx_value
			GameSettings.settings_changed.emit()
	await frames(0.5)
	alien.ai_enabled = false
	place_player(level.room_walk_point(room), Vector3(1.0, 0.0, -0.3))
	player.set_flashlight(not OS.get_cmdline_user_args().has("--lamp=off"))
	main.camera_rig.snap_to_target()
	main.hud.show_hint(0.0)
	match ui:
		"doc":
			var docs: Array[LoreDocument] = level.spawn_documents
			player.open_document(docs[0])
		"confirm":
			main.hud.ask_confirmation(null)
		"pause":
			main.pause_menu.open()
		"alien":
			reset_alien(player.global_position + Vector3(2.5, 0.0, 1.5), &"investigate")
			alien.state_machine.transition_to(&"investigate", {"position": player.global_position + Vector3(4.0, 0.0, -2.0)})
			alien.ai_enabled = true
			RunState.debug_view = true
			await frames(1.0)
			alien.ai_enabled = false
			alien.stop_moving()
		"alien_close":
			# Nahaufnahme von schräg vorn (Modell/IK prüfen), Alien läuft.
			park_alien()
			var spot: Vector3 = level.room_walk_point("ROOM_CREW")
			place_player(level.room_walk_point("ROOM_STORAGE_B"))
			reset_alien(spot)
			alien.move_to(alien.random_point_near(spot + Vector3(3.0, 0.0, 0.0), 0.5), alien.data.patrol_speed)
			await frames(0.6)
			var cam := Camera3D.new()
			main.add_child(cam)
			cam.global_position = alien.global_position + Vector3(2.2, 1.6, 2.4)
			cam.look_at(alien.global_position + Vector3(0.0, 0.4, 0.0))
			cam.current = true
			var lamp := OmniLight3D.new()
			lamp.omni_range = 8.0
			lamp.light_energy = 3.0
			cam.add_child(lamp)
			main.vision.suspend(true)
			main.hud.layer = -10
		"player_close":
			# Nahaufnahme der Spielerfigur von vorn-rechts (Modell, Blickrichtung, Haltung prüfen).
			var pcam := Camera3D.new()
			main.add_child(pcam)
			var pp: Vector3 = player.global_position
			# Versatz relativ zur Blickrichtung der Figur (vorn = -Z des Modell-Knotens).
			var facing: Basis = player.model.global_basis
			var offset: Vector3 = Vector3(-1.2, 1.9, 2.8) if OS.get_cmdline_user_args().has("--back") else Vector3(1.4, 1.7, -3.0)
			pcam.global_position = pp + facing * offset
			pcam.look_at(pp + Vector3(0.0, 1.0, 0.0))
			pcam.current = true
			var plamp := OmniLight3D.new()
			plamp.omni_range = 9.0
			plamp.light_energy = 3.0
			pcam.add_child(plamp)
			main.vision.suspend(true)
			main.hud.layer = -10
		"overview":
			# Übersicht von schräg oben mit Zusatzlicht (Raum-Optik prüfen).
			var ocam := Camera3D.new()
			main.add_child(ocam)
			var op: Vector3 = player.global_position
			ocam.global_position = op + Vector3(0.0, 7.5, 6.0)
			ocam.look_at(op + Vector3(0.0, 0.0, -0.5))
			ocam.current = true
			var olamp := OmniLight3D.new()
			olamp.omni_range = 16.0
			olamp.light_energy = 2.5
			ocam.add_child(olamp)
			main.vision.suspend(true)
			main.hud.layer = -10
		"pickups":
			# Alle Items nebeneinander vor dem Spieler (Weltmodelle und Hervorhebung prüfen).
			var seen: Dictionary = {}
			var row: int = 0
			var origin: Vector3 = player.global_position + Vector3(1.2, 0.0, 0.0)
			for node: Node in get_tree().get_nodes_in_group(&"interactables"):
				var pk: ItemPickup = node as ItemPickup
				if pk == null or pk.item == null or seen.has(pk.item.id):
					continue
				seen[pk.item.id] = true
				pk.global_position = origin + Vector3(0.0, 0.0, -1.8 + row * 0.6)
				row += 1
			var icam := Camera3D.new()
			main.add_child(icam)
			icam.global_position = origin + Vector3(1.9, 1.5, 0.0)
			icam.look_at(origin + Vector3(0.0, 0.2, 0.0))
			icam.current = true
			main.vision.suspend(true)
			main.hud.layer = -10
		"jumpscare":
			alien.global_position = player.global_position + Vector3(0.0, 0.0, -1.2)
			alien.look_at(player.global_position, Vector3.UP)
			main.jumpscare.attack_time = 30.0   # im Angriff einfrieren
			main.play_jumpscare()
			await frames(0.6)
		"end":
			RunState.steps_total = escape.route.steps.size()
			RunState.report_escape()
	if ui.begins_with("focus:"):
		# Nahaufnahme eines Knotens im Level (z. B. --ui=focus:PowerConsole), Props prüfen.
		var target: Node3D = level.find_child(ui.get_slice(":", 1), true, false) as Node3D
		print("Fokus: ", ui, " -> ", target)
		if target != null:
			var fcam := Camera3D.new()
			main.add_child(fcam)
			var tp: Vector3 = target.global_position + Vector3(0.0, 1.2, 0.0)
			fcam.global_position = tp + target.global_basis.z * 2.2 + Vector3(0.6, 0.6, 0.0)
			fcam.look_at(tp)
			fcam.current = true
			var flamp := OmniLight3D.new()
			flamp.omni_range = 8.0
			flamp.light_energy = 2.5
			fcam.add_child(flamp)
			main.vision.suspend(true)
			main.hud.layer = -10
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--anim="):
			# Spielerfigur in einem Clip einfrieren (--anim=Walk@0.4), Retargeting prüfen.
			var spec: String = arg.get_slice("=", 1)
			player.set_physics_process(false)
			var anim_player: AnimationPlayer = player.avatar.animation_player
			anim_player.play(StringName(spec.get_slice("@", 0)))
			anim_player.seek(float(spec.get_slice("@", 1)) if spec.contains("@") else 0.0, true)
			anim_player.speed_scale = 0.0
	await frames(1.5)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("Screenshot: ", path)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pick="):
			var xy: PackedStringArray = arg.get_slice("=", 1).split(",")
			_pick(Vector2(float(xy[0]), float(xy[1])))
	get_tree().quit()


## Debug: listet sichtbare Meshes, deren AABB der Bildstrahl durch `screen` trifft.
func _pick(screen: Vector2) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var from: Vector3 = cam.project_ray_origin(screen)
	var dir: Vector3 = cam.project_ray_normal(screen)
	for node: Node in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		var hit: Variant = box.intersects_ray(from, dir)
		if hit != null:
			var mat: Material = mi.material_override if mi.material_override != null else mi.get_active_material(0)
			print("PICK %s  aabb=%s  mat=%s" % [mi.get_path(), box, mat.resource_path if mat != null else "-"])


# --- P2-18 ---------------------------------------------------------------------

func _test_jumpscare() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # der Baum ist während des Jumpscares pausiert
	revive()
	place_player(level.room_walk_point("ROOM_CRYO"), Vector3.RIGHT)
	reset_alien(player.global_position + Vector3(1.0, 0.0, 0.0))
	alien.ai_enabled = false
	var js: Jumpscare = main.jumpscare
	var game_cam: Camera3D = get_viewport().get_camera_3d()
	# Voll
	GameSettings.jumpscare_reduced = false
	GameSettings.flashes_off = false
	var cut: Array = [false, false, false, false]
	var watch: Callable = func() -> void:
		cut[0] = cut[0] or (get_viewport().get_camera_3d() == js.get_node(^"Camera3D"))
		cut[1] = cut[1] or get_tree().paused
		cut[2] = cut[2] or (js.get_node(^"Overlay/Flash") as ColorRect).color.a > 0.1
		cut[3] = cut[3] or (js.get_node(^"Overlay/Distortion") as ColorRect).visible
	get_tree().process_frame.connect(watch)
	# --fixed-fps 60: Spielzeit = Frames / 60 (Wanduhr läuft im Test schneller).
	var f0: int = Engine.get_process_frames()
	await main.play_jumpscare()
	var took: float = float(Engine.get_process_frames() - f0) / 60.0
	get_tree().process_frame.disconnect(watch)
	check("P2-18 Jumpscare: Schnitt auf eigene Kamera, Welt pausiert", cut[0] and cut[1])
	check("P2-18 Voll: Blitz und Verzerrung", cut[2] and cut[3])
	check("P2-18 Danach Spielkamera zurück, Pause aufgehoben, Dauer ca. 1,6 s",
		get_viewport().get_camera_3d() == game_cam and not get_tree().paused and took > 1.4 and took < 2.5, "%.2f s" % took)
	# Reduziert
	GameSettings.jumpscare_reduced = true
	cut.fill(false)
	get_tree().process_frame.connect(watch)
	await main.play_jumpscare()
	get_tree().process_frame.disconnect(watch)
	check("P2-18 Reduziert: kein Blitz, keine Verzerrung", cut[0] and not cut[2] and not cut[3])
	GameSettings.jumpscare_reduced = false
	# Tod mit Jumpscare -> danach Run-Ende-Bildschirm
	main.jumpscare_on_death = true
	alien.catch_player()
	await frames(0.3)
	var during: bool = js.is_playing and not main.death_screen.visible
	while js.is_playing:
		await get_tree().process_frame
	await get_tree().process_frame
	check("P2-18 Tod: erst Jumpscare, dann Run-Statistik", during and main.death_screen.visible and player.is_dead)
	main.jumpscare_on_death = false
	process_mode = Node.PROCESS_MODE_INHERIT


# --- P2-17 ---------------------------------------------------------------------

func _test_procedural_rig() -> void:
	revive()
	var rig: ProceduralRig = alien.get_node(^"Model/Rig") as ProceduralRig
	check("P2-17 Rig: Spinnen-Modell, 8 Beine mit IK, Kopf mit LookAt", rig != null and rig.uses_model() and rig.leg_count == 8 and rig.skeleton.find_child("LegIK", true, false) is SpiderLegIK and rig.skeleton.find_child("HeadLook", true, false) is LookAtModifier3D)
	var start: Vector3 = level.room_walk_point("ROOM_CREW")
	place_player(level.room_walk_point("ROOM_STORAGE_B"))
	reset_alien(start)
	await frames(0.5)
	# Geradeaus laufen: geplante Füße dürfen nicht rutschen.
	var goal: Vector3 = alien.random_point_near(start + Vector3(4.0, 0.0, 0.0), 0.5)
	alien.ai_enabled = false
	alien.move_to(goal, alien.data.patrol_speed)
	var prev: Array[Vector3] = rig.feet.duplicate()
	var prev_step: Array[bool] = []
	for i: int in rig.leg_count:
		prev_step.append(rig.is_stepping(i))
	var max_slide: float = 0.0
	var steps: int = 0
	var max_ground: float = 0.0
	for f: int in 120:
		await get_tree().physics_frame
		for i: int in rig.leg_count:
			var stepping: bool = rig.is_stepping(i)
			if stepping and not prev_step[i]:
				steps += 1
			if not stepping and not prev_step[i]:
				max_slide = maxf(max_slide, rig.feet[i].distance_to(prev[i]))
				max_ground = maxf(max_ground, absf(rig.feet[i].y - alien.global_position.y))
			prev[i] = rig.feet[i]
			prev_step[i] = stepping
	alien.stop_moving()
	check("P2-17 Füße rutschen beim Gehen nicht (geplant < 1 cm), Schritte finden statt",
		max_slide < 0.01 and steps >= 6 and max_ground < 0.1, "Rutschen %.3f m, %d Schritte, Bodenabstand %.2f m" % [max_slide, steps, max_ground])
	# Beinhaltung: Gelenke nie im Boden, Knie nie nach unten geknickt (Gehen, Wenden, Rennen).
	var worst_clear: float = INF
	var bad_frames: int = 0
	var worst_tip: float = 0.0
	var route: Array[Vector3] = [start + Vector3(-3.0, 0.0, 2.0), start + Vector3(2.0, 0.0, -2.0), start]
	for k: int in route.size():
		alien.move_to(alien.random_point_near(route[k], 0.5), alien.data.hunt_speed if k == 1 else alien.data.patrol_speed)
		for f: int in 150:
			await get_tree().physics_frame
			var rep: Dictionary = rig.leg_pose_report()
			worst_clear = minf(worst_clear, rep["min_clearance"])
			worst_tip = maxf(worst_tip, rep["tip_error"])
			if rep["bad_knees"] > 0:
				bad_frames += 1
	alien.stop_moving()
	check("P2-17 Beine: Gelenke über dem Boden, Knie richtig herum, Fuß erreicht Ziel", worst_clear > -0.02 and bad_frames == 0 and worst_tip < 0.1,
		"tiefstes Gelenk %.2f m, Bilder mit verdrehtem Knie %d/450, größter Fußfehler %.2f m" % [worst_clear, bad_frames, worst_tip])
	# Kopf zeigt in Investigate auf die Geräuschquelle (seitlich vom Körper).
	var noise: Vector3 = alien.global_position + alien.global_transform.basis.x * 4.0
	alien.state_machine.transition_to(&"investigate", {"position": noise})
	alien.stop_moving()
	await frames(0.8)
	# Die Modifier wirken nur innerhalb des Skelett-Updates; danach lesen wir über die
	# Kopf-Anbindung (BoneAttachment3D), die genau diese Pose übernimmt.
	var head: Transform3D = rig.get_head_transform()
	var fwd: Vector3 = rig.get_head_forward()
	var to_noise: Vector3 = noise - head.origin
	fwd.y = 0.0
	to_noise.y = 0.0
	var angle: float = rad_to_deg(fwd.angle_to(to_noise))
	check("P2-17 Kopf zeigt in Investigate auf die Geräuschquelle", angle < 25.0, "%.0f°" % angle)
	park_alien()


# --- P2-15 FPS-Messung ---------------------------------------------------------

const BENCH_FILE: String = "user://playtest/bench.csv"
const BENCH_WARMUP: float = 1.0
const BENCH_SECONDS: float = 3.0
const BENCH_TURNS: int = 4
const BENCH_TARGET_FPS: float = 40.0
const QUALITY_ARGS: Dictionary = {"low": 0, "medium": 1, "high": 2}


func _bench() -> void:
	var load_ms: int = Time.get_ticks_msec()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--quality="):
			GameSettings.set_quality(int(QUALITY_ARGS.get(arg.get_slice("=", 1), 0)) as GameSettings.Quality)
	park_alien()
	main.hud.show_hint(0.0)
	player.set_flashlight(true)
	var rows: Array[PackedStringArray] = []
	var size: Vector2i = get_viewport().get_visible_rect().size
	print("FPS je Raum (Stufe %d, %dx%d, Ladezeit bis Spielbeginn %.1f s):" % [GameSettings.quality, size.x, size.y, load_ms / 1000.0])
	var worst: float = INF
	for key: String in level.get_room_keys():
		place_player(level.room_walk_point(key), Vector3.FORWARD)
		main.camera_rig.snap_to_target()
		await _real_wait(BENCH_WARMUP)
		var frames_start: int = Engine.get_frames_drawn()
		var t0: int = Time.get_ticks_usec()
		var slowest_ms: float = 0.0
		var last: int = t0
		# AP-10: Draw Calls und Dreiecke pro Bild (Höchstwert während der Drehung).
		var max_draws: int = 0
		var max_prims: int = 0
		while Time.get_ticks_usec() - t0 < int(BENCH_SECONDS * 1000000.0):
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			slowest_ms = maxf(slowest_ms, (now - last) / 1000.0)
			last = now
			max_draws = maxi(max_draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			max_prims = maxi(max_prims, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			# Langsam umdrehen, damit jede Richtung gemessen wird.
			var turn: float = float(now - t0) / (BENCH_SECONDS * 1000000.0) * TAU
			player.look_direction = Vector3(sin(turn), 0.0, -cos(turn))
		var fps: float = (Engine.get_frames_drawn() - frames_start) / ((Time.get_ticks_usec() - t0) / 1000000.0)
		worst = minf(worst, fps)
		var preset: QualityPreset = GameSettings.get_quality_preset()
		var budget_ok: bool = max_draws <= preset.max_draw_calls and max_prims <= preset.max_primitives
		print("  %-22s %6.1f FPS   langsamster Frame %5.1f ms   Draw Calls %4d / %d   Dreiecke %7d / %d   %s%s" % [
			tr(key), fps, slowest_ms, max_draws, preset.max_draw_calls, max_prims, preset.max_primitives,
			"OK" if fps >= BENCH_TARGET_FPS else "UNTER 40", "" if budget_ok else "  ÜBER BUDGET"])
		rows.append(PackedStringArray([key, "%.1f" % fps, "%.1f" % slowest_ms, str(max_draws), str(max_prims)]))
	DirAccess.make_dir_recursive_absolute("user://playtest")
	var file: FileAccess = FileAccess.open(BENCH_FILE, FileAccess.WRITE)
	if file != null:
		file.store_csv_line(PackedStringArray(["room", "avg_fps", "slowest_frame_ms", "max_draw_calls", "max_primitives", "quality", "resolution", "load_s"]))
		for r: PackedStringArray in rows:
			file.store_csv_line(r + PackedStringArray([str(GameSettings.quality), "%dx%d" % [size.x, size.y], "%.1f" % (load_ms / 1000.0)]))
		file.close()
	print("Schlechtester Raum: %.1f FPS (Ziel %d). CSV: %s" % [worst, int(BENCH_TARGET_FPS), ProjectSettings.globalize_path(BENCH_FILE)])
	get_tree().quit()


func _real_wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


# --- Lizenzen & Credits (2026-12-11) ----------------------------------------------

func _test_credits() -> void:
	var entries: Array[Dictionary] = CreditsScreen.load_entries()
	check("Credits: asset_credits.json lädt und ist nicht leer", not entries.is_empty(), "%d Einträge" % entries.size())
	var missing: Array[String] = []
	var no_folder: Array[String] = []
	for entry: Dictionary in entries:
		for field: String in CreditsScreen.REQUIRED_FIELDS:
			if String(entry.get(field, "")).strip_edges() == "":
				missing.append("%s.%s" % [entry.get("name", "?"), field])
		var folder: String = String(entry.get("folder", ""))
		if folder != "" and not DirAccess.dir_exists_absolute(folder):
			no_folder.append(folder)
	check("Credits: jeder Eintrag hat name, license, source", missing.is_empty(), ", ".join(missing))
	check("Credits: jedes Asset-Verzeichnis (folder) existiert", no_folder.is_empty(), ", ".join(no_folder))
	var screen: CreditsScreen = (load("res://scenes/ui/credits/credits_screen.tscn") as PackedScene).instantiate() as CreditsScreen
	add_child(screen)
	await get_tree().process_frame
	var rows: int = screen.get_node("%CreditsList").get_child_count()
	screen.queue_free()
	check("Credits: Screen instanziert und listet alle Einträge", rows == entries.size(), "%d Zeilen" % rows)
	# Pausenmenü: Reiter öffnen und mit Zurück verlassen.
	revive()
	main.pause_menu.open()
	main.pause_menu.get_node("%PauseCreditsButton").pressed.emit()
	var credits: Control = main.pause_menu.get_node("%PauseCreditsScreen") as Control
	var shown: bool = credits.visible
	credits.get_node("%CreditsBack").pressed.emit()
	var back: bool = not credits.visible and (main.pause_menu.get_node("%PauseBox") as Control).visible
	main.pause_menu.close()
	check("Credits: Reiter im Pausenmenü öffnet und schließt", shown and back)




# --- Lauscher bleibt nicht hängen (2026-12-13) --------------------------------------

## Navmesh-Löcher: Kein begehbarer Navmesh-Punkt am Boden darf tief in einem Hindernis liegen,
## das das Alien blockiert (früher: Generator hohl gebacken, Deko-Kollision nicht im Bake).
## Geprüft werden Ecken und Kantenmitten aller Polygone mit einer Kapsel von
## STUCK_PROBE_RADIUS (Rasterung erlaubt am Türrahmen ein paar Zentimeter).
func _test_alien_unstuck() -> void:
	var holes: Array[String] = _navmesh_holes(level, STUCK_PROBE_RADIUS)
	check("STUCK Navmesh läuft nicht durch Hindernisse", holes.is_empty(), str(holes.slice(0, 5)))
	# Dieselbe Prüfung für viele Seeds: Kopie der Karte tiefer bauen, prüfen, freigeben.
	var saved: int = RunState.run_seed
	var bad: Array[String] = []
	for s: int in range(1, STUCK_NAV_SEED_COUNT + 1):
		RunState.start_run(s)
		var copy: SliceLevel = main.slice_level_scene.instantiate() as SliceLevel
		copy.position = Vector3(0.0, STUCK_NAV_SEED_OFFSET, 0.0)
		add_child(copy)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var found: Array[String] = _navmesh_holes(copy, STUCK_PROBE_RADIUS)
		if not found.is_empty():
			bad.append("seed %d: %s" % [s, found[0]])
		copy.queue_free()
		await get_tree().physics_frame
	RunState.start_run(saved)
	PowerGrid.reset(level.slice.get_start_power())
	check("STUCK Navmesh ohne Löcher für Seeds 1–%d" % STUCK_NAV_SEED_COUNT, bad.is_empty(),
		"%d Seeds: %s" % [bad.size(), str(bad.slice(0, 3))])
	# Festklemmen erzwingen: Kiste (nicht im Navmesh) mitten in den Weg, KI an.
	park_alien()
	place_player(level.get_shaft_center())
	var start: Vector3 = level.room_center("ROOM_STORAGE_B")
	var goal: Vector3 = level.room_center("ROOM_CORRIDOR_B")
	var map: RID = alien.get_world_3d().navigation_map
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, start, goal, true)
	var block_at: Vector3 = path[mini(2, path.size() - 1)] if path.size() > 1 else goal
	var blocker := StaticBody3D.new()
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = STUCK_BLOCKER_SIZE
	shape.shape = box
	blocker.add_child(shape)
	add_child(blocker)
	blocker.global_position = Vector3(block_at.x, STUCK_BLOCKER_SIZE.y * 0.5, block_at.z)
	alien.global_position = start
	alien.ai_enabled = true
	alien.state_machine.transition_to(&"patrol", {"destination": goal})
	var recoveries: int = alien.stuck_recoveries
	var give_ups: int = alien.stuck_give_ups
	var longest: float = await _longest_stall(STUCK_SCENARIO_SECONDS, goal)
	var reached: bool = _stall_min_distance < STUCK_GOAL_DISTANCE
	blocker.queue_free()
	check("STUCK Festgeklemmt: weicht aus, kommt herum oder wählt neues Ziel",
		alien.stuck_recoveries > recoveries and (reached or alien.stuck_give_ups > give_ups),
		"Versuche %d, aufgegeben %d, Ziel erreicht %s" % [alien.stuck_recoveries - recoveries, alien.stuck_give_ups - give_ups, reached])
	check("STUCK Steht nie länger als %.0f s still" % STUCK_MAX_STALL, longest <= STUCK_MAX_STALL, "%.1f s" % longest)
	# Kurzer freier Lauf: Patrouille ohne Spieler, nirgends längerer Stillstand.
	alien.global_position = level.alien_spawn
	alien.state_machine.transition_to(&"patrol")
	longest = await _longest_stall(STUCK_FREE_RUN_SECONDS)
	check("STUCK Freie Patrouille ohne Hänger", longest <= STUCK_MAX_STALL, "längster Stillstand %.1f s" % longest)
	park_alien()


## Längster Stillstand (s), während das Alien laufen will; merkt sich den kleinsten Abstand zu
## `watch` in _stall_min_distance. Ein toter Spieler wird zurückgeholt.
func _longest_stall(seconds: float, watch: Vector3 = Vector3.ZERO) -> float:
	_stall_min_distance = INF
	var last: Vector3 = alien.global_position
	var still: float = 0.0
	var longest: float = 0.0
	for i: int in int(seconds * 60.0):
		await get_tree().physics_frame
		if player.is_dead:
			revive()
			place_player(level.get_shaft_center())
		var moved: float = Vector2(alien.global_position.x - last.x, alien.global_position.z - last.z).length()
		last = alien.global_position
		_stall_min_distance = minf(_stall_min_distance, alien.flat_distance_to(watch))
		if alien.has_move_target and not alien.nav_agent.is_navigation_finished() and moved < STUCK_STILL_STEP:
			still += 1.0 / 60.0
			longest = maxf(longest, still)
		else:
			still = 0.0
	return longest


## Prüft das Navmesh von `lvl` (darf verschoben sein, z. B. eine Kopie für einen anderen Seed).
func _navmesh_holes(lvl: GrayboxLevel, probe_radius: float) -> Array[String]:
	var nav: NavigationMesh = lvl.nav_region.navigation_mesh
	var to_world: Transform3D = lvl.nav_region.global_transform
	var base_y: float = lvl.global_position.y
	var verts: PackedVector3Array = nav.get_vertices()
	var points: PackedVector3Array = PackedVector3Array(verts)
	for p: int in nav.get_polygon_count():
		var poly: PackedInt32Array = nav.get_polygon(p)
		for i: int in poly.size():
			points.append((verts[poly[i]] + verts[poly[(i + 1) % poly.size()]]) * 0.5)
	var capsule := CapsuleShape3D.new()
	capsule.radius = probe_radius
	capsule.height = STUCK_PROBE_HEIGHT
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = capsule
	# Türen (Interactable) öffnet das Alien selbst; es zählen nur feste Hindernisse.
	params.collision_mask = alien.collision_mask & ~(1 << 3)
	params.exclude = [alien.get_rid()]
	var space: PhysicsDirectSpaceState3D = alien.get_world_3d().direct_space_state
	var holes: Array[String] = []
	for local: Vector3 in points:
		var v: Vector3 = to_world * local
		if v.y - base_y > STUCK_FLOOR_NAV_MAX_Y:
			continue   # Inseln auf Kryokammern/Kapsel: unerreichbar, harmlos
		params.transform = Transform3D(Basis.IDENTITY, Vector3(v.x, base_y + STUCK_PROBE_HEIGHT * 0.5 + STUCK_PROBE_LIFT, v.z))
		var hits: Array[Dictionary] = space.intersect_shape(params, 1)
		if not hits.is_empty():
			var hit: Node3D = hits[0]["collider"] as Node3D
			holes.append("%s %s %s" % [(v - Vector3(0.0, base_y, 0.0)).snapped(Vector3.ONE * 0.01),
				lvl.room_at(v - Vector3(0.0, base_y, 0.0)), _describe_body(hit)])
	return holes


## Für Fehlermeldungen: Pfad, Lage, Ebene und Kistengröße eines Körpers.
func _describe_body(body: Node3D) -> String:
	var sizes: Array[String] = []
	for shape: Node in body.find_children("*", "CollisionShape3D", true, false):
		var box: BoxShape3D = (shape as CollisionShape3D).shape as BoxShape3D
		sizes.append(str(box.size) if box != null else (shape as CollisionShape3D).shape.get_class())
	return "%s @%s layer %d %s" % [body.get_path(), body.global_position.snapped(Vector3.ONE * 0.01),
		(body as CollisionObject3D).collision_layer if body is CollisionObject3D else -1, ",".join(sizes)]


## Langzeit-Simulation (nicht Teil von --test=p2): KI an, Spieler im Schacht, misst Stillstände.
##   godot --headless --fixed-fps 60 --path . -- --test=stuck --seed=3 [--sim=600]
func _run_stuck() -> void:
	await frames(0.5)
	var seconds: float = STUCK_LONG_RUN_SECONDS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sim="):
			seconds = float(arg.get_slice("=", 1))
	place_player(level.get_shaft_center())
	alien.ai_enabled = true
	var longest: float = await _longest_stall(seconds)
	check("STUCK Langlauf %.0f s ohne Hänger" % seconds, longest <= STUCK_MAX_STALL,
		"seed %d, längster Stillstand %.1f s, Ausweichen %d, aufgegeben %d" % [RunState.run_seed, longest, alien.stuck_recoveries, alien.stuck_give_ups])
	print("\n==== STUCK: %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)
