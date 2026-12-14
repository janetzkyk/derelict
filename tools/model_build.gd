extends SceneTree
## Modell-Werkstatt (nur Werkzeug, nicht im Export): baut die eigenen Modelle mit ProcMesh und
## speichert sie als ArrayMesh-Dateien unter res://assets/models/derelict/meshes/.
## Die Szenen (Kryokammer, Rettungskapsel, Konsole, Maschinen, Funkgerät, Flasche) verweisen
## auf diese Dateien; zur Laufzeit wird nichts gebaut.
##
## Aufruf: godot --headless --path . -s res://tools/model_build.gd
## Maße in Metern, +Y oben, Ursprung mittig am Boden (Ausnahmen stehen am Modell).

const OUT_DIR: String = "res://assets/models/derelict/meshes/"
const MAT_DIR: String = "res://resources/art/materials/"

var m: Dictionary = {}
var _report: PackedStringArray = PackedStringArray()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_load_materials()
	_cryo_pod()
	_escape_pod()
	_pod_console()
	_generator_bank()
	_transformer()
	_radio()
	_bottle()
	print("\n".join(_report))
	quit()


# --- Materialien -----------------------------------------------------------------

func _load_materials() -> void:
	for key: String in ["medbay_plastic", "brushed_steel", "anthracite_paint", "bluegray_panel", "rubber",
			"hazard_stripes", "pipe_band_ochre", "pipe_band_bluegray", "machine_panels"]:
		m[key] = load(MAT_DIR + key + ".tres")
	var p: ArtPalette = ArtPalette.current()
	m["cryo_glass"] = _save_mat("cryo_glass", _glass(Color(0.62, 0.66, 0.68, 0.2), 0.06))
	m["frost_glass"] = _save_mat("frost_glass", _glass(Color(0.7, 0.72, 0.73, 0.5), 0.35))
	m["bottle_glass"] = _save_mat("bottle_glass", _glass(Color(0.33, 0.25, 0.15, 0.6), 0.12))
	m["screen_amber"] = _save_mat("screen_amber", _glow(p.amber, 0.9, Color(0.04, 0.03, 0.02)))
	m["glow_warm"] = _save_mat("glow_warm", _glow(p.neutral_warm, 1.3, p.neutral_warm))
	m["lamp_red"] = _save_mat("lamp_red", _glow(p.emergency, 1.8, Color(0.2, 0.03, 0.02)))
	var skin := StandardMaterial3D.new()
	skin.resource_name = "cryo_occupant"
	skin.albedo_color = Color(0.42, 0.4, 0.38)
	skin.roughness = 0.75
	m["occupant"] = _save_mat("cryo_occupant", skin)
	var ceramic := StandardMaterial3D.new()
	ceramic.resource_name = "ceramic"
	ceramic.albedo_color = p.medbay_plastic.darkened(0.1)
	ceramic.roughness = 0.25
	m["ceramic"] = _save_mat("ceramic", ceramic)


func _glass(color: Color, roughness: float) -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = color
	g.roughness = roughness
	g.metallic = 0.2
	g.metallic_specular = 0.7
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	return g


func _glow(color: Color, energy: float, albedo: Color) -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.albedo_color = albedo
	g.emission_enabled = true
	g.emission = color
	g.emission_energy_multiplier = energy
	g.roughness = 0.3
	return g


func _save_mat(name: String, mat: StandardMaterial3D) -> Material:
	mat.resource_name = name
	var path: String = MAT_DIR + name + ".tres"
	ResourceSaver.save(mat, path)
	return load(path)


func _save(pm: ProcMesh, name: String) -> void:
	var mesh: ArrayMesh = pm.commit()
	var tris: int = 0
	for s: int in mesh.get_surface_count():
		tris += mesh.surface_get_array_len(s) / 3
	var path: String = OUT_DIR + name + ".res"
	var err: Error = ResourceSaver.save(mesh, path)
	_report.append("%-28s %6d Dreiecke  %s  %s" % [name, tris, str(mesh.get_aabb().size), "ok" if err == OK else "FEHLER %d" % err])


# --- Kryokammer (Medbay) -----------------------------------------------------------
# Liegt entlang Z, Kopfteil bei -Z. Kollision bleibt unter 1 m (Sichtstrahlen laufen auf 1 m),
# man schaut über die Kammer hinweg. Deckel und Insasse sind eigene Meshes (Deckel öffnet).

const POD_LID_HINGE: Vector3 = Vector3(0.42, 0.68, 0.15)
const POD_LID_RADIUS: float = 0.42
const POD_LID_LENGTH: float = 1.9
const POD_LID_FLATTEN: float = 0.6


func _cryo_pod() -> void:
	var b := ProcMesh.new()
	# Sockel, Wanne, Zierband, Rand
	b.box(m.anthracite_paint, Vector3(0, 0.07, 0.1), Vector3(0.92, 0.14, 2.1), 0.02)
	b.box(m.medbay_plastic, Vector3(0, 0.39, 0.15), Vector3(1.08, 0.5, 2.0), 0.07)
	b.box(m.bluegray_panel, Vector3(0, 0.42, 0.2), Vector3(1.1, 0.07, 1.6), 0.01)
	b.box(m.brushed_steel, Vector3(0, 0.66, 0.15), Vector3(1.0, 0.04, 2.0), 0.015)
	# Liegefläche mit Kopfpolster
	b.box(m.rubber, Vector3(0, 0.69, 0.2), Vector3(0.74, 0.03, 1.66), 0.01)
	b.box(m.rubber, Vector3(0, 0.71, -0.55), Vector3(0.4, 0.05, 0.2), 0.02)
	b.box(m.glow_warm, Vector3(0, 0.695, -0.74), Vector3(0.6, 0.012, 0.025), 0.0)
	# Kopfteil mit schrägem Bedienfeld, Lüftungsschlitzen und Anzeige
	b.box(m.anthracite_paint, Vector3(0, 0.43, -1.0), Vector3(1.0, 0.86, 0.3), 0.03)
	var desk := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(35.0)), Vector3(0, 0.86, -0.93))
	b.box(m.bluegray_panel, Vector3.ZERO, Vector3(0.92, 0.04, 0.22), 0.01, desk)
	b.box(m.screen_amber, Vector3(-0.12, 0.022, 0.0), Vector3(0.36, 0.01, 0.13), 0.0, desk)
	for i: int in 3:
		b.box(m.rubber, Vector3(0.22 + i * 0.07, 0.025, 0.0), Vector3(0.04, 0.015, 0.04), 0.005, desk)
	for i: int in 4:
		b.box(m.rubber, Vector3(0, 0.22 + i * 0.07, -0.845), Vector3(0.6, 0.025, 0.01), 0.0)
	# Schläuche vom Kopfteil zum Boden und in die Wanne
	for side: float in [-1.0, 1.0]:
		b.hose(m.rubber, PackedVector3Array([Vector3(side * 0.3, 0.62, -1.15), Vector3(side * 0.32, 0.55, -1.24),
			Vector3(side * 0.34, 0.3, -1.26), Vector3(side * 0.36, 0.05, -1.2), Vector3(side * 0.38, 0.03, -1.05)]), 0.035)
		b.hose(m.pipe_band_ochre, PackedVector3Array([Vector3(side * 0.42, 0.5, -0.85), Vector3(side * 0.52, 0.48, -0.75),
			Vector3(side * 0.55, 0.47, -0.6)]), 0.022)
		# Griffstange an der Seite
		b.cylinder(m.brushed_steel, Vector3(side * 0.56, 0.52, -0.45), Vector3(side * 0.56, 0.52, 0.75), 0.018, 8)
		for z: float in [-0.45, 0.75]:
			b.cylinder(m.brushed_steel, Vector3(side * 0.53, 0.52, z), Vector3(side * 0.575, 0.52, z), 0.015, 6)
	# Fußende: Trittblech
	b.box(m.brushed_steel, Vector3(0, 0.2, 1.155), Vector3(0.86, 0.12, 0.02), 0.005)
	b.box(m.hazard_stripes, Vector3(0, 0.08, 1.155), Vector3(0.86, 0.05, 0.02), 0.0)
	_save(b, "cryo_pod_body")

	# Deckel: halbe, flache Kapsel aus Glas um die Längsachse, Ursprung im Scharnier (+X).
	var lid := ProcMesh.new()
	var to_z := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	var lid_xf := Transform3D(Basis.from_scale(Vector3(1, POD_LID_FLATTEN, 1)), Vector3.ZERO) \
		* Transform3D(to_z, Vector3(-POD_LID_HINGE.x, 0.0, -POD_LID_LENGTH * 0.5))
	lid.lathe(m.cryo_glass, ProcMesh.capsule_profile(POD_LID_RADIUS, POD_LID_LENGTH, 6), lid_xf, 24, PI, TAU)
	# Stahlrahmen um den Deckel und Griff an der freien Seite
	lid.box(m.brushed_steel, Vector3(-POD_LID_HINGE.x, 0.015, 0.0), Vector3(0.88, 0.03, 0.05), 0.008,
		Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)))
	for z: float in [-0.5, 0.0, 0.5]:
		var arch := Transform3D(Basis.from_scale(Vector3(1, POD_LID_FLATTEN, 1)), Vector3.ZERO) \
			* Transform3D(to_z, Vector3(-POD_LID_HINGE.x, 0.0, z - 0.02))
		lid.lathe(m.brushed_steel, PackedVector2Array([Vector2(POD_LID_RADIUS - 0.005, 0), Vector2(POD_LID_RADIUS + 0.012, 0),
			Vector2(POD_LID_RADIUS + 0.012, 0.04), Vector2(POD_LID_RADIUS - 0.005, 0.04)]), arch, 16, PI, TAU)
	lid.cylinder(m.brushed_steel, Vector3(-0.86, 0.04, -0.3), Vector3(-0.86, 0.04, 0.3), 0.014, 8)
	_save(lid, "cryo_pod_lid")

	# Insasse unter dem Frostglas (dunkle, liegende Gestalt), Ursprung wie der Körper.
	var occ := ProcMesh.new()
	var flat := Basis.from_scale(Vector3(1, 0.65, 1))
	occ.lathe(m.occupant, ProcMesh.capsule_profile(0.17, 0.78, 4), Transform3D(flat, Vector3.ZERO) * Transform3D(to_z, Vector3(0, 0.82 / 0.65, -0.58)), 12)
	occ.lathe(m.occupant, ProcMesh.capsule_profile(0.105, 0.24, 4), Transform3D(to_z, Vector3(0, 0.8, -0.78)), 12)
	for side: float in [-1.0, 1.0]:
		occ.lathe(m.occupant, ProcMesh.capsule_profile(0.07, 0.9, 3), Transform3D(to_z, Vector3(side * 0.09, 0.77, 0.18)), 8)
		occ.lathe(m.occupant, ProcMesh.capsule_profile(0.05, 0.62, 3), Transform3D(to_z, Vector3(side * 0.22, 0.76, -0.45)), 8)
	_save(occ, "cryo_pod_occupant")


# --- Rettungskapsel (Kapseldeck) -----------------------------------------------------
# Liegt entlang Z in einer Startwiege, Luke an +X (wie bisher). Rumpf 4 m, Durchmesser 1,9 m.

func _escape_pod() -> void:
	var b := ProcMesh.new()
	var to_z := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	var hull_xf := Transform3D(to_z, Vector3(0, 1.0, -2.0))
	b.lathe(m.bluegray_panel, PackedVector2Array([Vector2(0, 0), Vector2(0.7, 0), Vector2(0.85, 0.08), Vector2(0.92, 0.3),
		Vector2(0.95, 0.6), Vector2(0.95, 2.6), Vector2(0.9, 3.1), Vector2(0.78, 3.5), Vector2(0.55, 3.8),
		Vector2(0.28, 3.97), Vector2(0, 4.0)]), hull_xf, 36)
	# Bänder, Nasenring
	for y: float in [0.55, 1.6, 2.45]:
		b.ring(m.anthracite_paint, 0.9, 0.975, y, y + 0.14, hull_xf, 36)
	b.ring(m.pipe_band_ochre, 0.85, 0.915, 3.05, 3.15, hull_xf, 36)
	# Triebwerk: Düse und vier Steuerdüsen
	b.lathe(m.brushed_steel, PackedVector2Array([Vector2(0, 0.02), Vector2(0.3, 0.02), Vector2(0.4, -0.16),
		Vector2(0.36, -0.16), Vector2(0.26, -0.02), Vector2(0, -0.02)]), hull_xf, 24)
	b.ring(m.anthracite_paint, 0.18, 0.31, -0.01, 0.03, hull_xf, 24)
	for i: int in 4:
		var a: float = PI * 0.25 + i * PI * 0.5
		var c := Vector3(cos(a) * 0.68, 1.0 + sin(a) * 0.68, -2.0)
		b.cylinder(m.anthracite_paint, c, c + Vector3(0, 0, -0.1), 0.07, 10)
	# Luke an +X: Rahmen, Tür, Gefahrenstreifen, Griff, Bullaugen
	b.box(m.anthracite_paint, Vector3(0.9, 1.0, 0.2), Vector3(0.16, 1.15, 1.35), 0.03)
	b.box(m.rubber, Vector3(0.985, 1.0, 0.2), Vector3(0.04, 0.95, 1.15), 0.01)
	for y: float in [0.5, 1.5]:
		b.box(m.hazard_stripes, Vector3(1.0, y, 0.2), Vector3(0.02, 0.06, 1.15), 0.0)
	b.cylinder(m.brushed_steel, Vector3(1.0, 1.0, 0.55), Vector3(1.05, 1.0, 0.55), 0.02, 8)
	b.cylinder(m.brushed_steel, Vector3(1.05, 0.85, 0.55), Vector3(1.05, 1.15, 0.55), 0.018, 8)
	for z: float in [1.05, 1.45]:
		var port := ProcMesh.axis_transform(Vector3(0.8, 1.35, z), Vector3(0.95, 1.35, z))
		b.lathe(m.brushed_steel, PackedVector2Array([Vector2(0.11, 0), Vector2(0.15, 0), Vector2(0.15, 0.12), Vector2(0.11, 0.12)]), port, 16)
		b.lathe(m.frost_glass, PackedVector2Array([Vector2(0, 0.1), Vector2(0.11, 0.1)]), port, 16)
		b.lathe(m.glow_warm, PackedVector2Array([Vector2(0, 0.06), Vector2(0.11, 0.06)]), port, 12)
	# Startwiege: zwei Sättel mit Klammern
	for z: float in [-1.2, 1.2]:
		b.box(m.anthracite_paint, Vector3(0, 0.16, z), Vector3(1.7, 0.32, 0.45), 0.03)
		b.box(m.brushed_steel, Vector3(0, 0.33, z), Vector3(1.2, 0.03, 0.5), 0.01)
		for side: float in [-1.0, 1.0]:
			var arm := Transform3D(Basis(Vector3.FORWARD, side * deg_to_rad(28.0)), Vector3(side * 0.78, 0.45, z))
			b.box(m.brushed_steel, Vector3.ZERO, Vector3(0.14, 0.55, 0.34), 0.02, arm)
			b.box(m.hazard_stripes, Vector3(0, 0.2, 0), Vector3(0.145, 0.06, 0.345), 0.0, arm)
	# Versorgungsschlauch vom Rumpf zum Boden (Westseite)
	b.hose(m.rubber, PackedVector3Array([Vector3(-0.3, 1.92, -0.8), Vector3(-0.75, 1.75, -0.85), Vector3(-1.05, 1.35, -0.9),
		Vector3(-1.2, 0.8, -0.85), Vector3(-1.25, 0.05, -0.6), Vector3(-1.2, 0.04, -0.2)]), 0.06, 10)
	b.box(m.anthracite_paint, Vector3(-0.3, 1.9, -0.8), Vector3(0.24, 0.1, 0.24), 0.02)
	_save(b, "escape_pod")


# --- Startkonsole (Kapseldeck) -------------------------------------------------------
# Kollision 1,6 x 1,1 x 0,6; Bedienseite +Z.

func _pod_console() -> void:
	var b := ProcMesh.new()
	b.box(m.rubber, Vector3(0, 0.05, 0.02), Vector3(1.5, 0.1, 0.52), 0.01)
	b.box(m.anthracite_paint, Vector3(0, 0.5, 0), Vector3(1.6, 0.8, 0.6), 0.03)
	b.box(m.bluegray_panel, Vector3(0, 0.45, 0.301), Vector3(1.3, 0.5, 0.01), 0.0)
	for i: int in 5:
		b.box(m.rubber, Vector3(0, 0.28 + i * 0.07, 0.31), Vector3(0.9, 0.025, 0.01), 0.0)
	var desk := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(22.0)), Vector3(0, 0.95, 0.05))
	b.box(m.anthracite_paint, Vector3.ZERO, Vector3(1.6, 0.08, 0.62), 0.02, desk)
	b.box(m.bluegray_panel, Vector3(0, 0.041, 0), Vector3(1.4, 0.01, 0.48), 0.0, desk)
	# Tastenreihen und Startschalter unter Schutzkappe
	for row: int in 2:
		for i: int in 8:
			var mat: Material = m.screen_amber if (i + row) % 3 == 0 else m.rubber
			b.box(mat, Vector3(-0.62 + i * 0.07, 0.05, 0.08 - row * 0.1), Vector3(0.045, 0.02, 0.06), 0.005, desk)
	b.box(m.hazard_stripes, Vector3(0.45, 0.05, 0.0), Vector3(0.3, 0.012, 0.3), 0.0, desk)
	b.cylinder(m.lamp_red, Vector3(0.45, 0.05, 0.0), Vector3(0.45, 0.1, 0.0), 0.07, 16, desk)
	b.box(m.frost_glass, Vector3(0.45, 0.14, 0.0), Vector3(0.2, 0.08, 0.2), 0.01, desk)
	# Rückwand mit zwei Bildschirmen
	b.box(m.anthracite_paint, Vector3(0, 1.22, -0.2), Vector3(1.6, 0.5, 0.18), 0.03)
	for x: float in [-0.4, 0.4]:
		b.box(m.rubber, Vector3(x, 1.24, -0.105), Vector3(0.62, 0.36, 0.02), 0.01)
		b.box(m.screen_amber, Vector3(x, 1.24, -0.093), Vector3(0.54, 0.29, 0.01), 0.0)
		# Zeilen-Raster über dem Bildschirm (wirkt wie Text, nicht wie eine leuchtende Fläche)
		for j: int in 6:
			var w: float = 0.46 - float((j * 7) % 4) * 0.08
			b.box(m.rubber, Vector3(x - (0.46 - w) * 0.5, 1.36 - j * 0.045, -0.087), Vector3(w, 0.022, 0.002), 0.0)
	# Kabelkanal zur Wand
	b.box(m.anthracite_paint, Vector3(0.6, 0.75, -0.36), Vector3(0.2, 1.5, 0.12), 0.02)
	_save(b, "pod_console")


# --- Generatorblock (Engineering, 9 x 5 m, Höhe 2,2 m) ------------------------------
# Zwei liegende Generatortrommeln vorn (+Z), Turbine in der Mitte, Schaltschränke hinten,
# Rohrleitungen oben. Wird auf das Maschinen-Rechteck gestreckt (Kollision bleibt die Kiste).

func _generator_bank() -> void:
	var b := ProcMesh.new()
	b.box(m.anthracite_paint, Vector3(0, 0.1, 0), Vector3(9.0, 0.2, 5.0), 0.04)
	b.box(m.hazard_stripes, Vector3(0, 0.2, 2.47), Vector3(8.9, 0.03, 0.06), 0.0)
	# Schaltschränke hinten
	for i: int in 6:
		var x: float = -3.75 + i * 1.5
		b.box(m.machine_panels, Vector3(x, 1.18, -1.85), Vector3(1.42, 1.96, 1.2), 0.04)
		b.box(m.anthracite_paint, Vector3(x, 1.18, -1.24), Vector3(1.2, 1.7, 0.02), 0.0)
		b.box(m.screen_amber, Vector3(x - 0.3, 1.7, -1.225), Vector3(0.36, 0.2, 0.01), 0.0)
		for j: int in 6:
			b.box(m.rubber, Vector3(x + 0.25, 0.6 + j * 0.12, -1.225), Vector3(0.5, 0.04, 0.01), 0.0)
	# Generatortrommeln
	var to_x := Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
	for cx: float in [-2.45, 2.45]:
		var drum := Transform3D(to_x, Vector3(cx - 1.75, 1.08, 0.95))
		b.lathe(m.bluegray_panel, PackedVector2Array([Vector2(0, 0), Vector2(0.7, 0), Vector2(0.86, 0.12),
			Vector2(0.86, 3.38), Vector2(0.7, 3.5), Vector2(0, 3.5)]), drum, 28)
		for k: int in 8:
			var y0: float = 0.35 + k * 0.38
			b.ring(m.anthracite_paint, 0.84, 0.92, y0, y0 + 0.08, drum, 28)
		for y: float in [-0.08, 3.5]:
			b.ring(m.brushed_steel, 0.0, 0.5, y, y + 0.08, drum, 20)
		# Fundament-Sättel
		for dx: float in [-1.1, 1.1]:
			b.box(m.anthracite_paint, Vector3(cx + dx, 0.45, 0.95), Vector3(0.35, 0.5, 1.5), 0.03)
		b.box(m.hazard_stripes, Vector3(cx, 1.08, 1.84), Vector3(1.2, 0.08, 0.02), 0.0)
	# Turbine zwischen den Trommeln
	b.lathe(m.brushed_steel, PackedVector2Array([Vector2(0, 0.2), Vector2(0.62, 0.2), Vector2(0.7, 0.35), Vector2(0.7, 1.7),
		Vector2(0.55, 1.95), Vector2(0.3, 2.05), Vector2(0, 2.05)]), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.8)), 28)
	for y: float in [0.6, 1.1, 1.55]:
		b.ring(m.pipe_band_ochre, 0.69, 0.74, y, y + 0.1, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.8)), 28)
	for side: float in [-1.0, 1.0]:
		b.cylinder(m.brushed_steel, Vector3(side * 0.6, 1.08, 0.9), Vector3(side * 0.72, 1.08, 0.92), 0.3, 16)
	# Rohrleitungen oben und Fallrohre
	for z: float in [-1.0, -0.6]:
		b.cylinder(m.pipe_band_bluegray, Vector3(-4.4, 2.08, z), Vector3(4.4, 2.08, z), 0.1, 12)
		for x: float in [-3.6, -1.2, 1.2, 3.6]:
			b.ring(m.anthracite_paint, 0.1, 0.13, 0.0, 0.08, ProcMesh.axis_transform(Vector3(x, 2.08, z), Vector3(x + 1, 2.08, z)), 12)
	for x: float in [-2.45, 2.45]:
		b.hose(m.pipe_band_bluegray, PackedVector3Array([Vector3(x, 1.9, 0.6), Vector3(x, 2.08, 0.2), Vector3(x, 2.08, -0.6)]), 0.09, 12)
	b.cylinder(m.pipe_band_ochre, Vector3(0, 2.05, 0.8), Vector3(0, 2.12, -1.0), 0.13, 12)
	# Laufsteg-Geländer vorn
	for x: float in [-4.2, -0.9, 0.9, 4.2]:
		b.cylinder(m.brushed_steel, Vector3(x, 0.2, 2.3), Vector3(x, 1.05, 2.3), 0.025, 8)
	for x0: float in [-4.2, 0.9]:
		b.cylinder(m.hazard_stripes, Vector3(x0, 1.05, 2.3), Vector3(x0 + 3.3, 1.05, 2.3), 0.025, 8)
	_save(b, "generator_bank")


# --- Transformator (Engineering, 2 x 2 m, Höhe 2,2 m) -------------------------------

func _transformer() -> void:
	var b := ProcMesh.new()
	b.box(m.anthracite_paint, Vector3(0, 0.08, 0), Vector3(2.0, 0.16, 2.0), 0.03)
	b.box(m.machine_panels, Vector3(0, 0.95, 0), Vector3(1.5, 1.6, 1.5), 0.05)
	b.box(m.hazard_stripes, Vector3(0, 1.55, 0), Vector3(1.52, 0.1, 1.52), 0.0)
	# Kühlrippen an zwei Seiten
	for side: float in [-1.0, 1.0]:
		for i: int in 9:
			var z: float = -0.6 + i * 0.15
			b.box(m.anthracite_paint, Vector3(side * 0.85, 0.85, z), Vector3(0.2, 1.2, 0.03), 0.005)
	# Isolatoren und Klemmen oben
	for x: float in [-0.45, 0.0, 0.45]:
		var base := Vector3(x, 1.75, 0.0)
		var prof := PackedVector2Array([Vector2(0, 0)])
		for k: int in 5:
			prof.append(Vector2(0.12, k * 0.08))
			prof.append(Vector2(0.06, k * 0.08 + 0.04))
		prof.append(Vector2(0.05, 0.42))
		prof.append(Vector2(0, 0.42))
		b.lathe(m.ceramic, prof, Transform3D(Basis.IDENTITY, base), 14)
		b.cylinder(m.brushed_steel, base + Vector3(0, 0.42, 0), base + Vector3(0, 0.46, -0.6), 0.025, 8)
	# Anzeige und Kabelkanal
	b.box(m.screen_amber, Vector3(0, 1.2, 0.751), Vector3(0.4, 0.18, 0.01), 0.0)
	b.box(m.anthracite_paint, Vector3(0.6, 0.6, 0.8), Vector3(0.2, 1.0, 0.12), 0.02)
	_save(b, "transformer")


# --- Funkgerät (Item, Fernköder) ----------------------------------------------------

func _radio() -> void:
	var b := ProcMesh.new()
	b.box(m.bluegray_panel, Vector3(0, 0.1, 0), Vector3(0.3, 0.18, 0.12), 0.015)
	b.box(m.rubber, Vector3(0, 0.1, 0), Vector3(0.31, 0.06, 0.125), 0.01)
	b.box(m.anthracite_paint, Vector3(-0.05, 0.1, 0.061), Vector3(0.17, 0.13, 0.005), 0.0)
	for i: int in 5:
		b.box(m.rubber, Vector3(-0.05, 0.05 + i * 0.025, 0.065), Vector3(0.15, 0.008, 0.004), 0.0)
	b.box(m.screen_amber, Vector3(0.09, 0.14, 0.062), Vector3(0.08, 0.04, 0.004), 0.0)
	for x: float in [0.07, 0.115]:
		b.cylinder(m.brushed_steel, Vector3(x, 0.07, 0.06), Vector3(x, 0.07, 0.085), 0.014, 10)
	# Tragegriff
	b.hose(m.brushed_steel, PackedVector3Array([Vector3(-0.12, 0.19, 0), Vector3(-0.1, 0.24, 0), Vector3(0.08, 0.24, 0),
		Vector3(0.1, 0.19, 0)]), 0.009, 8)
	# Antenne, leicht geneigt
	b.cylinder(m.rubber, Vector3(0.12, 0.19, -0.03), Vector3(0.12, 0.23, -0.03), 0.012, 8)
	b.cylinder(m.brushed_steel, Vector3(0.12, 0.23, -0.03), Vector3(0.16, 0.5, -0.05), 0.005, 6)
	_save(b, "radio")


# --- Flasche (Wurf-Köder) -----------------------------------------------------------

func _bottle() -> void:
	var prof := PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.008), Vector2(0.038, 0.15),
		Vector2(0.03, 0.185), Vector2(0.013, 0.21), Vector2(0.012, 0.25), Vector2(0, 0.25)])
	for centered: bool in [false, true]:
		var b := ProcMesh.new()
		# Liegend und um den Mittelpunkt für das Wurfobjekt, sonst stehend auf dem Boden.
		var xf := Transform3D.IDENTITY
		if centered:
			xf = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, 0, 0.13))
		b.lathe(m.bottle_glass, prof, xf, 16)
		b.ring(m.medbay_plastic, 0.0385, 0.04, 0.05, 0.11, xf, 16)
		b.lathe(m.brushed_steel, PackedVector2Array([Vector2(0, 0.245), Vector2(0.015, 0.245), Vector2(0.015, 0.262), Vector2(0, 0.262)]), xf, 12)
		_save(b, "bottle_flying" if centered else "bottle")
