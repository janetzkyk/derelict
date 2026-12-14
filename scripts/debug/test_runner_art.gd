extends Node
## Automatische Prüfungen des Art-Pass (AP-01 bis AP-10). Aufruf:
##   godot --headless --fixed-fps 60 --path . -- --test=art [--report=res://docs/ART_CHECK.md]
## Schreibt zusätzlich den Budget-Bericht des Art-Checks (AP-02).
## Main setzt `main` vor dem Einhängen (call down).

const REPORT_DEFAULT: String = "user://art_check.md"
const TEST_COLOR: Color = Color(0.9, 0.1, 0.6)
const FLICKER_SECONDS: float = 6.0
## Verbotene Farbtöne (Grad): Grün, Cyan, Neonblau, Magenta (Art Direction 3.2).
const FORBIDDEN_HUE_MIN: float = 70.0
const FORBIDDEN_HUE_MAX: float = 330.0
## Ab dieser Sättigung gilt eine Farbe als „Signal" (kaltweiß hat ca. 0,14).
const SIGNAL_SATURATION: float = 0.3
## Kegelwinkel der Taschenlampe (Art Direction 5.2).
const BEAM_MIN_DEG: float = 30.0
const BEAM_MAX_DEG: float = 35.0
const POWER_SECTION: StringName = &"pod_deck"
const POWER_ROOM: String = "ROOM_POD_DECK"
const KIT_PATH: String = "res://resources/art/kit/kit_library.tres"
const KIT_TEST_LEVEL: String = "res://scenes/levels/slice/slice_level.tscn"
## Mindestumfang des Baukastens (Art Direction 2.3: ca. 25 Teile).
const KIT_MIN_PARTS: int = 25
const KIT_REQUIRED_DECALS: PackedStringArray = ["hazard", "oil", "scratches", "blood", "slime", "sign_warning", "logo", "arrows"]
const KIT_SECTIONS: PackedStringArray = ["medbay", "engineering", "pod_deck", "bridge", "reactor_core", "research_lab",
	"crew_quarters", "hangar", "hydroponics", "life_support", "airlock", "corridor"]

var main: Main
var player: Player
var alien: Alien
var level: SliceLevel
var results: Array[String] = []
var failures: int = 0
## Gezielte Auswahl (TestCatalog, --test=unit:…/impact:…); leer = volle Suite.
var _only: Array[String] = []


func _ready() -> void:
	player = main.player
	alien = main.alien
	level = main.level as SliceLevel
	_run.call_deferred()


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


func _run() -> void:
	await frames(0.5)
	alien.ai_enabled = false
	_only = TestCatalog.selected_functions("art")
	if _want("_test_art_check"):
		_test_art_check()
	if _want("_test_palette"):
		await _test_palette()
	if _want("_test_flashlight"):
		_test_flashlight()
	if _want("_test_quality"):
		await _test_quality()
	if _want("_test_flicker"):
		await _test_flicker()
	if _want("_test_post_fx"):
		await _test_post_fx()
	if _want("_test_power_lights"):
		await _test_power_lights()
	if _want("_test_shadow_proxies"):
		_test_shadow_proxies()
	if _want("_test_colors"):
		_test_colors()
	if _want("_test_room_materials"):
		_test_room_materials()
	if _want("_test_listener"):
		await _test_listener()
	if _want("_test_highlight"):
		await _test_highlight()
	if _want("_test_kit"):
		await _test_kit()
	print("\n==== ART: %d checks, %d failed ====" % [results.size(), failures])
	get_tree().quit(1 if failures > 0 else 0)


# --- AP-02 ---------------------------------------------------------------------

func _test_art_check() -> void:
	var report: String = REPORT_DEFAULT
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			report = arg.get_slice("=", 1)
	var result: Dictionary = ArtCheck.run(ArtBudgets.current())
	ArtCheck.write_report(result, report)
	var violations: Array = result["violations"]
	for v: Variant in violations:
		print("  ART-CHECK  ", v)
	check("AP-02 Art-Check listet Verstöße (Bericht geschrieben)", int(result["textures"]) > 0 and int(result["models"]) > 0 and FileAccess.file_exists(report),
		"%d Texturen, %d Modelle, %.0f MB, %d Verstöße -> %s" % [int(result["textures"]), int(result["models"]), float(result["texture_mb"]), violations.size(), report])


# --- AP-01 ---------------------------------------------------------------------

func _test_palette() -> void:
	var palette: ArtPalette = ArtPalette.current()
	var old: Color = palette.emergency
	var old_amber: Color = palette.amber
	palette.emergency = TEST_COLOR
	palette.amber = TEST_COLOR
	palette.apply_shader_globals()
	await get_tree().process_frame
	var lights_ok: bool = true
	for entry: Array in level.get_emergency_lights():
		lights_ok = lights_ok and (entry[0] as OmniLight3D).light_color.is_equal_approx(TEST_COLOR)
	var lamps: Array[Node] = get_tree().root.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n is StatusLamp)
	var lamp_ok: bool = not lamps.is_empty()
	for lamp: Node in lamps:
		lamp_ok = lamp_ok and (lamp as StatusLamp).get_color().is_equal_approx(TEST_COLOR)
	palette.emergency = old
	palette.amber = old_amber
	palette.apply_shader_globals()
	# Shader lesen dieselben Werte als globale Uniforms (apply_shader_globals); zur Laufzeit
	# lässt sich ein globaler Parameter nicht zurücklesen, darum zählen hier Lichter und Lampen.
	check("AP-01 Signalfarbe an einer Stelle ändert Notlichter und Status-Lampen", lights_ok and lamp_ok,
		"%d Notlichter, %d Status-Lampen" % [level.get_emergency_lights().size(), lamps.size()])


# --- AP-04 ---------------------------------------------------------------------

func _test_flashlight() -> void:
	var light: SpotLight3D = player.flashlight
	var full: float = light.spot_angle * 2.0
	check("AP-04 Taschenlampe kaltweiß aus der Palette, Kegel 30-35°, Schatten an",
		light.light_color.is_equal_approx(ArtPalette.current().flashlight) and full >= BEAM_MIN_DEG and full <= BEAM_MAX_DEG and light.shadow_enabled,
		"Kegel %.0f°" % full)
	var mat: ShaderMaterial = (main.vision.get_node(^"OverlayLayer/Overlay") as ColorRect).material as ShaderMaterial
	var dim: float = float(mat.get_shader_parameter(&"outside_brightness"))
	check("AP-04 Zone C auf ca. 10-15 % Helligkeit, weicher Rand 6-8°", dim >= 0.1 and dim <= 0.15 and main.vision.soft_edge_deg >= 6.0 and main.vision.soft_edge_deg <= 8.0,
		"Helligkeit %.2f, Rand %.1f°" % [dim, main.vision.soft_edge_deg])


# --- AP-07 ---------------------------------------------------------------------

func _test_quality() -> void:
	var old: GameSettings.Quality = GameSettings.quality
	var vp: Viewport = get_viewport()
	var style: FlashlightStyle = player.get_node(^"FlashlightStyle") as FlashlightStyle
	GameSettings.set_quality(GameSettings.Quality.LOW)
	await get_tree().process_frame
	var env: Environment = (main.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	var low_ok: bool = style.is_beam_mesh_visible() and not env.volumetric_fog_enabled and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA \
		and is_equal_approx(vp.scaling_3d_scale, 0.75) and vp.positional_shadow_atlas_size == 2048
	GameSettings.set_quality(GameSettings.Quality.HIGH)
	await get_tree().process_frame
	var high_ok: bool = not style.is_beam_mesh_visible() and env.volumetric_fog_enabled and vp.use_taa and player.flashlight.light_volumetric_fog_energy > 0.0
	check("AP-07 Umschalten zur Laufzeit (Niedrig: 75 %, FXAA, Lichtkegel-Mesh; Hoch: TAA, Nebelstrahl)", low_ok and high_ok)
	GameSettings.set_quality(old)
	OS.set_environment(GameSettings.STEAM_DECK_ENV, "1")
	var deck: GameSettings.Quality = GameSettings.platform_default_quality()
	OS.unset_environment(GameSettings.STEAM_DECK_ENV)
	check("AP-07 Niedrig ist Standard auf dem Steam Deck", deck == GameSettings.Quality.LOW and GameSettings.platform_default_quality() == GameSettings.DEFAULT_QUALITY)


# --- AP-03 / AP-06 Flackern ----------------------------------------------------

func _test_flicker() -> void:
	var flickers: Array[Node] = get_tree().root.find_children("*", "OmniLight3D", true, false).filter(func(n: Node) -> bool: return n is FlickerLight)
	var old: bool = GameSettings.flashes_off
	for f: Node in flickers:
		(f as FlickerLight).off_events = 0
	await frames(FLICKER_SECONDS)
	var max_rate: float = 0.0
	for f: Node in flickers:
		max_rate = maxf(max_rate, float((f as FlickerLight).off_events) / FLICKER_SECONDS)
	check("AP-03 Lampen flackern höchstens 3-mal pro Sekunde", max_rate <= FlickerLight.MAX_FLASHES_PER_SECOND, "%d Lampen, max %.2f/s" % [flickers.size(), max_rate])
	GameSettings.flashes_off = true
	for f: Node in flickers:
		(f as FlickerLight).off_events = 0
	await frames(FLICKER_SECONDS)
	var total: int = 0
	for f: Node in flickers:
		total += (f as FlickerLight).off_events
	GameSettings.flashes_off = old
	check("AP-06 Mit Blitze-aus kein Flackern über 1 Hz (keine Ausfälle, sanftes Atmen %.2f Hz)" % FlickerLight.CALM_FREQUENCY_HZ,
		total == 0 and FlickerLight.CALM_FREQUENCY_HZ <= 1.0, "%d Ausfälle" % total)


# --- AP-06 ---------------------------------------------------------------------

func _test_post_fx() -> void:
	var fx: PostFx = main.post_fx
	fx.force_pulse(1.0)
	await frames(0.1)
	var full_px: float = fx.get_aberration_px()
	var old: Array[float] = [GameSettings.effect_grain, GameSettings.effect_aberration, GameSettings.effect_vignette]
	GameSettings.set_effect_grain(0.0)
	GameSettings.set_effect_aberration(0.0)
	GameSettings.set_effect_vignette(0.0)
	await frames(0.1)
	var off_ok: bool = not (fx.get_node(^"Effect") as ColorRect).visible and is_zero_approx(fx.get_aberration_px())
	GameSettings.set_effect_grain(old[0])
	GameSettings.set_effect_aberration(old[1])
	GameSettings.set_effect_vignette(old[2])
	fx.force_pulse(-1.0)
	fx.pulse_source.pulse = 0.0
	await frames(1.0)
	var rest_px: float = fx.get_aberration_px()
	check("AP-06 Aberration folgt dem Puls, Effekte einzeln bis 0 regelbar",
		full_px > rest_px and rest_px > 0.0 and off_ok and fx.get_pulse() < 0.5,
		"%.1f px bei Puls 1, %.1f px in Ruhe" % [full_px, rest_px])
	var old_shake: GameSettings.CameraShake = GameSettings.camera_shake
	GameSettings.set_camera_shake(GameSettings.CameraShake.OFF)
	var shake_off: float = GameSettings.get_camera_shake_factor()
	GameSettings.set_camera_shake(old_shake)
	check("AP-06 Kamera-Wackeln abschaltbar", is_zero_approx(shake_off))


# --- AP-03 Strom ---------------------------------------------------------------

func _test_power_lights() -> void:
	var was: bool = PowerGrid.is_powered(POWER_SECTION)
	PowerGrid.set_powered(POWER_SECTION, false)
	await get_tree().process_frame
	var dark: Dictionary = _room_light_summary(POWER_ROOM)
	PowerGrid.set_powered(POWER_SECTION, true)
	await get_tree().process_frame
	var lit: Dictionary = _room_light_summary(POWER_ROOM)
	PowerGrid.set_powered(POWER_SECTION, was)
	check("AP-03 Strom aus im Kapseldeck: nur rotes Notlicht; Strom an: neutral-warm, Notlicht aus",
		int(dark["room"]) == 0 and int(dark["emergency"]) > 0 and int(lit["room"]) > 0 and int(lit["emergency"]) == 0,
		"aus: %s / an: %s" % [dark, lit])
	var probes: int = get_tree().get_nodes_in_group(&"reflection_probes").size()
	var lightmaps: int = get_tree().root.find_children("*", "LightmapGI", true, false).size()
	check("AP-03 Kein gebackenes Licht (keine LightmapGI, keine einmal gerenderten Reflection Probes)", probes == 0 and lightmaps == 0)


func _room_light_summary(room: String) -> Dictionary:
	var room_lights: int = 0
	var emergency: int = 0
	for entry: Array in level.get_emergency_lights():
		if String(entry[1]) == room and (entry[0] as OmniLight3D).is_visible_in_tree():
			emergency += 1
	for light: OmniLight3D in level._room_power_lights.get(room, []):
		if light.is_visible_in_tree():
			room_lights += 1
	return {"room": room_lights, "emergency": emergency}


# --- AP-05 ---------------------------------------------------------------------

func _test_shadow_proxies() -> void:
	var cut: int = 0
	var missing: int = 0
	var walls: int = 0
	var body_proxies: int = 0
	for node: Node in level.find_children(SliceArt.SHADOW_PROXY_NAME, "MeshInstance3D", true, false):
		if node.get_parent() is StaticBody3D:
			body_proxies += 1
	for node: Node in level.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.name == SliceArt.SHADOW_PROXY_NAME or not SliceArt.is_cut_material(mi.material_override):
			continue
		cut += 1
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			missing += 1
			continue
		# Wände: Schattenkopie hängt an der Kollision (gleiche Box), sonst am Mesh selbst.
		if mi.name == "WallVisual":
			walls += 1
			continue
		var proxy: MeshInstance3D = mi.get_node_or_null(NodePath(SliceArt.SHADOW_PROXY_NAME)) as MeshInstance3D
		if proxy == null or proxy.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			missing += 1
	check("AP-05 Geschnittene Wände werfen Schatten über ungeschnittene Kopie (kein Licht-Leck)", cut > 0 and missing == 0 and body_proxies > 0 and walls > 0,
		"%d geschnittene Meshes, %d ohne Schattenkopie, %d Wand-Schattenkopien" % [cut, missing, body_proxies])


# --- Farb-Test (Art Direction 1 / 3.2) -----------------------------------------

func _test_colors() -> void:
	var bad: Array[String] = []
	for node: Node in get_tree().root.find_children("*", "Light3D", true, false):
		var light: Light3D = node as Light3D
		if light.is_visible_in_tree() and _forbidden(light.light_color):
			bad.append("%s %s" % [light.name, light.light_color])
	for node: Node in level.find_children("*", "GeometryInstance3D", true, false):
		var mat: BaseMaterial3D = (node as GeometryInstance3D).material_override as BaseMaterial3D
		if mat != null and mat.emission_enabled and mat.emission_energy_multiplier > 0.0 and _forbidden(mat.emission):
			bad.append("%s Emission %s" % [node.name, mat.emission])
	check("Farb-Test: keine grünen, cyanfarbenen, blauen oder magenta Lichter/Leuchtflächen im Slice", bad.is_empty(), ", ".join(bad.slice(0, 6)))


func _forbidden(c: Color) -> bool:
	return c.s >= SIGNAL_SATURATION and c.v > 0.05 and c.h * 360.0 > FORBIDDEN_HUE_MIN and c.h * 360.0 < FORBIDDEN_HUE_MAX


func _test_room_materials() -> void:
	var per_room: Dictionary = {}
	for node: Node in level.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var room: String = level.room_at(mi.global_transform * mi.get_aabb().get_center())
		if room == "":
			continue
		var set: Dictionary = per_room.get(room, {})
		if mi.material_override != null:
			set[mi.material_override] = String(mi.get_parent().name) + "/" + String(mi.name)
		else:
			for s: int in mi.mesh.get_surface_count():
				var m: Material = mi.get_active_material(s)
				if m != null:
					set[m] = String(mi.get_parent().name) + "/" + String(mi.name)
		per_room[room] = set
	var limit: int = ArtBudgets.current().max_materials_per_room
	var worst: String = ""
	var worst_count: int = 0
	for room: Variant in per_room:
		var n: int = (per_room[room] as Dictionary).size()
		if n > worst_count:
			worst_count = n
			worst = String(room)
	# Nur gemeldet, nicht hart geprüft: Kit-Props bringen eigene Materialien mit (ASSET-Arbeit).
	var counts: PackedStringArray = []
	for room: Variant in per_room:
		counts.append("%s %d" % [room, (per_room[room] as Dictionary).size()])
	counts.sort()
	print("  INFO  Materialien je Raum: " + ", ".join(counts))
	if worst != "":
		var names: PackedStringArray = []
		for m: Variant in per_room[worst]:
			var mat: Material = m as Material
			var label: String = mat.resource_name if mat.resource_name != "" else mat.resource_path.get_file()
			if label == "" and mat is ShaderMaterial and (mat as ShaderMaterial).shader != null:
				label = "(%s)" % (mat as ShaderMaterial).shader.resource_path.get_file()
			names.append((label if label != "" else mat.get_class()) + "@" + String(per_room[worst][m]))
		names.sort()
		print("  INFO  Materialien in %s: %s" % [worst, ", ".join(names)])
	print("  INFO  Materialien je Raum: höchstens %d in %s (Budget %d)" % [worst_count, worst, limit])
	check("AP-02 Materialien je Raum gezählt", worst_count > 0, "max %d in %s (Budget %d)" % [worst_count, worst, limit])


# --- AP-09 ---------------------------------------------------------------------

func _test_listener() -> void:
	var features: ListenerFeatures = alien.get_node_or_null(^"ListenerFeatures") as ListenerFeatures
	if features == null:
		check("AP-09 Lauscher-Merkmale vorhanden", false)
		return
	var chitin_ok: bool = true
	var rig: ProceduralRig = alien.get_node(^"Model/Rig") as ProceduralRig
	for node: Node in rig.model_instance.find_children("*", "MeshInstance3D", true, false):
		chitin_ok = chitin_ok and (node as MeshInstance3D).material_override == features.chitin_material
	var chitin: StandardMaterial3D = features.chitin_material as StandardMaterial3D
	check("AP-09 Chitin: fast schwarz, Rauheit 0,15-0,25, Clearcoat",
		chitin_ok and chitin.roughness >= 0.15 and chitin.roughness <= 0.25 and chitin.clearcoat_enabled and chitin.albedo_color.v < 0.12)
	alien.state_machine.transition_to(&"investigate", {"position": alien.global_position + Vector3(3.0, 0.0, 0.0)})
	await frames(1.0)
	var listen: float = features.get_membrane_opening()
	alien.state_machine.transition_to(&"patrol", {})
	alien.set_jumpscare_pose(true)
	await frames(0.5)
	var jaws: float = features.get_mandible_opening()
	alien.set_jumpscare_pose(false)
	check("AP-09 Membranen stellen sich beim Lauschen auf, Mandibeln klappen im Jumpscare auf",
		features.get_part_count() == 6 and listen > 0.9 and jaws > 0.9, "Membranen %.2f, Mandibeln %.2f" % [listen, jaws])


# --- AP-06 Interaktions-Hervorhebung -------------------------------------------

func _test_highlight() -> void:
	var pickups: Array[Node] = get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is ItemPickup)
	if pickups.is_empty():
		check("AP-06 Interaktions-Hervorhebung", false, "kein Item")
		return
	var target: Node3D = pickups[0] as Node3D
	var old: bool = GameSettings.interaction_highlight
	GameSettings.set_interaction_highlight(true)
	player.global_position = target.global_position + Vector3(0.6, 0.0, 0.0)
	player.look_direction = Vector3.LEFT
	player.aim_locked = true
	await frames(0.5)
	var on: int = main.interaction_highlight.get_highlighted_count()
	GameSettings.set_interaction_highlight(false)
	await frames(0.2)
	var off: int = main.interaction_highlight.get_highlighted_count()
	GameSettings.set_interaction_highlight(old)
	check("AP-06 Interaktions-Hervorhebung (Option) legt Kontur um benutzbare Objekte", on > 0 and off == 0,
		"an: %d Meshes, aus: %d, Ziel %s" % [on, off, player.current_interactable])


# --- P3-01 Baukasten -----------------------------------------------------------

func _test_kit() -> void:
	var kit: KitLibrary = load(KIT_PATH) as KitLibrary
	var budgets: ArtBudgets = ArtBudgets.current()
	check("P3-01 Baukasten geladen", kit != null)
	if kit == null:
		return
	# Teile: Umfang, Kategorien, Budget je Teil.
	var by_cat: Dictionary = {}
	var over: Array[String] = []
	var broken: Array[String] = []
	for part: KitPart in kit.parts:
		if part == null or (part.scene == null and part.mesh == null):
			broken.append(str(part.id if part != null else "null"))
			continue
		by_cat[part.category] = int(by_cat.get(part.category, 0)) + 1
		var tris: int = 0
		for piece: Array in KitBuilder._pieces(part, Color(0, 0, 0, 0), false):
			tris += ArtCheck.triangle_count(piece[0] as Mesh)
		if tris > budgets.tris_kit_part:
			over.append("%s %d" % [part.id, tris])
	var C := KitPart.Category
	var needed: Dictionary = {C.WALL: 5, C.CORNER_INNER: 1, C.CORNER_OUTER: 1, C.WALL_END: 1, C.BULKHEAD_FRAME: 1,
		C.FLOOR: 3, C.FLOOR_EDGE: 1, C.PIPE: 4, C.CABLE_DUCT: 1, C.LAMP: 1, C.EMERGENCY_LIGHT: 1, C.TERMINAL_NICHE: 1}
	var missing: Array[String] = []
	for cat: Variant in needed:
		if int(by_cat.get(cat, 0)) < int(needed[cat]):
			missing.append(C.keys()[cat])
	check("P3-01 Baukasten mit mindestens %d Teilen in allen Kategorien" % KIT_MIN_PARTS,
		kit.parts.size() >= KIT_MIN_PARTS and missing.is_empty() and broken.is_empty(),
		"%d Teile, fehlt %s, defekt %s" % [kit.parts.size(), missing, broken])
	check("P3-01 Kit-Teile im Dreiecks-Budget (%d)" % budgets.tris_kit_part, over.is_empty(), str(over))
	# Sektions-Varianten: alle Sektionen, nur vorhandene Teile, Materialien je Sektion im Budget.
	var bad_styles: Array[String] = []
	var worst_materials: int = 0
	var worst_mb: float = 0.0
	for s: String in KIT_SECTIONS:
		var style: KitStyle = kit.styles.get(s) as KitStyle
		if style == null:
			bad_styles.append(s + " fehlt")
			continue
		var ids: Array[StringName] = style.wall_parts.duplicate()
		for extra: StringName in [style.floor_part, style.floor_edge_part, kit.corner_inner, kit.corner_outer, kit.bulkhead_frame]:
			if extra != &"":
				ids.append(extra)
		if style.pipes:
			ids.append_array([kit.pipe_straight, kit.pipe_bend, kit.pipe_valve])
		if style.cable_duct:
			ids.append(kit.cable_duct)
		var mats: Dictionary = {}
		var paths: PackedStringArray = PackedStringArray()
		for id: StringName in ids:
			var part: KitPart = kit.get_part(id)
			if part == null:
				bad_styles.append("%s: %s" % [s, id])
				continue
			for piece: Array in KitBuilder._pieces(part, style.tint, true):
				var mesh: Mesh = piece[0] as Mesh
				for i: int in mesh.get_surface_count():
					mats[mesh.surface_get_material(i)] = true
			paths.append(part.scene.resource_path if part.scene != null else part.mesh.resource_path)
		worst_materials = maxi(worst_materials, mats.size())
		worst_mb = maxf(worst_mb, _texture_mb(paths))
	check("P3-01 Sektions-Varianten für alle %d Bereiche (nur Teil- und Materialtausch)" % KIT_SECTIONS.size(), bad_styles.is_empty(), str(bad_styles))
	check("P3-01 Materialien je Sektion <= %d" % budgets.max_materials_per_room, worst_materials <= budgets.max_materials_per_room, "höchstens %d" % worst_materials)
	check("P3-01 Texturspeicher je Sektion im Budget (%.0f MB)" % budgets.texture_memory_mb, worst_mb <= budgets.texture_memory_mb, "höchstens %.0f MB" % worst_mb)
	# Decal-Atlas.
	var atlas: DecalAtlas = kit.decal_atlas
	var missing_decals: Array[String] = []
	for r: String in KIT_REQUIRED_DECALS:
		if atlas == null or not atlas.has_region(r):
			missing_decals.append(r)
	var size_ok: bool = atlas != null and atlas.texture != null and atlas.texture.get_width() == budgets.decal_atlas_size
	check("P3-01 Decal-Atlas %d² mit allen Pflicht-Bereichen" % budgets.decal_atlas_size, size_ok and missing_decals.is_empty(), "fehlt %s" % str(missing_decals))
	# Kollision und Navmesh: Kit-Fassung = prozedurale Fassung.
	var plain: Dictionary = await _build_isolated(null)
	var with_kit: Dictionary = await _build_isolated(kit)
	check("P3-01 Test-Karte komplett aus Kit-Teilen (Wände, Ecken, Böden, Ränder, Rohre)", int(with_kit["kit_nodes"]) > 0 and int(with_kit["kit_parts"]) >= 8,
		"%d Bündel, %d verschiedene Teile, %d Teile gesetzt" % [int(with_kit["kit_nodes"]), int(with_kit["kit_parts"]), int(with_kit["kit_count"])])
	check("P3-01 Kollision identisch zur prozeduralen Fassung", plain["shapes"] == with_kit["shapes"] and int(with_kit["kit_bodies"]) == 0,
		"%d / %d Formen, Kit-Körper %d %s" % [(plain["shapes"] as Array).size(), (with_kit["shapes"] as Array).size(), int(with_kit["kit_bodies"]), _shape_diff(plain["shapes"] as Array, with_kit["shapes"] as Array)])
	check("P3-01 Navmesh identisch zur prozeduralen Fassung", plain["nav"] == with_kit["nav"], "%s / %s" % [plain["nav"], with_kit["nav"]])


## Baut die Test-Karte in einer eigenen Welt (eigene Physik und Navigation) mit oder ohne Kit.
func _build_isolated(kit: KitLibrary) -> Dictionary:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(8, 8)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var lvl: SliceLevel = (load(KIT_TEST_LEVEL) as PackedScene).instantiate() as SliceLevel
	lvl.kit = kit
	vp.add_child(lvl)
	if not lvl.is_built:
		await lvl.build_finished
	await frames(0.2)
	var shapes: Array[String] = []
	for node: Node in lvl.find_children("*", "CollisionShape3D", true, false):
		var cs: CollisionShape3D = node as CollisionShape3D
		if cs.shape == null:
			continue
		shapes.append("%s %s %s" % [cs.global_position.snapped(Vector3.ONE * 0.001), cs.shape.get_class(), cs.shape.get_debug_mesh().get_aabb().size.snapped(Vector3.ONE * 0.001)])
	shapes.sort()
	var nav: NavigationMesh = lvl.nav_region.navigation_mesh
	var area: float = 0.0
	var verts: PackedVector3Array = nav.get_vertices() if nav != null else PackedVector3Array()
	for i: int in (nav.get_polygon_count() if nav != null else 0):
		var poly: PackedInt32Array = nav.get_polygon(i)
		for k: int in range(1, poly.size() - 1):
			area += 0.5 * (verts[poly[k]] - verts[poly[0]]).cross(verts[poly[k + 1]] - verts[poly[0]]).length()
	var kit_nodes: int = 0
	var kit_bodies: int = 0
	var part_ids: Dictionary = {}
	for root_name: String in [KitBuilder.ROOT_NAME, KitBuilder.ROOT_NAME + "Floors"]:
		var root: Node = lvl.get_node_or_null(root_name)
		if root == null:
			continue
		kit_bodies += root.find_children("*", "CollisionObject3D", true, false).size()
		for n: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
			kit_nodes += 1
			part_ids[n.get_meta(&"kit_part", &"")] = true
	var count: int = 0
	for k: Variant in KitBuilder.last_stats:
		count += int(KitBuilder.last_stats[k])
	var out: Dictionary = {"shapes": shapes, "nav": "%d Polygone, %.1f m²" % [nav.get_polygon_count() if nav != null else 0, area],
		"kit_nodes": kit_nodes, "kit_bodies": kit_bodies, "kit_parts": part_ids.size(), "kit_count": count}
	vp.queue_free()
	await get_tree().process_frame
	return out


## Geschätzter Texturspeicher (MB) aller Texturen, von denen die Dateien abhängen.
func _texture_mb(paths: PackedStringArray) -> float:
	var bytes: float = 0.0
	for path: String in ArtCheck.collect_dependencies(paths):
		if not ArtCheck.TEXTURE_EXTENSIONS.has(path.get_extension().to_lower()):
			continue
		var tex: Texture2D = load(path) as Texture2D
		if tex != null:
			bytes += float(tex.get_width() * tex.get_height()) * ArtCheck.BYTES_VRAM * ArtCheck.MIPMAP_FACTOR
	return bytes / ArtCheck.BYTES_PER_MB


## Erste Unterschiede zweier Formlisten (Diagnose).
func _shape_diff(a: Array, b: Array) -> String:
	var only_a: Array = a.filter(func(s: Variant) -> bool: return not b.has(s))
	var only_b: Array = b.filter(func(s: Variant) -> bool: return not a.has(s))
	return "nur prozedural %s, nur Kit %s" % [str(only_a.slice(0, 3)), str(only_b.slice(0, 3))] if not only_a.is_empty() or not only_b.is_empty() else ""
