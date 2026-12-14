extends SceneTree
## Baukasten-Werkstatt (P3-01, nur Werkzeug, nicht im Export):
## 1. eigene Kit-Teile mit ProcMesh (Rohre, Kabelkanal, Lampen, Terminal-Nische, Schott-Pfosten)
##    als ArrayMesh unter res://assets/models/derelict/kit/
## 2. Decal-Atlas (2048²) aus dem CC0-Decal-Blatt des Quaternius-MegaKits plus eigenen,
##    prozeduralen Flecken (Öl, Blut, Kratzer, Schleim, Gefahrenstreifen) -> res://assets/decals/
## 3. die Bibliothek res://resources/art/kit/kit_library.tres (Teile + Sektions-Varianten).
##    Achtung: Schritt 3 überschreibt Änderungen im Inspector.
##
## Aufruf: godot --headless --path . -s res://tools/kit_build.gd
## Wandteile: Rückseite auf x = 0 (Wandfläche), +X zeigt in den Raum, Länge entlang Z (mittig),
## y = 0 am Boden bzw. an der Montagehöhe (Rohre, Kabelkanal).

const MESH_DIR: String = "res://assets/models/derelict/kit/"
const MAT_DIR: String = "res://resources/art/materials/"
const KIT_DIR: String = "res://resources/art/kit/"
const MEGA: String = "res://assets/models/biotech/mega_"
const ATLAS_PATH: String = "res://assets/decals/decal_atlas.png"
const ATLAS_SIZE: int = 2048
const SOURCE_DECALS: String = "res://assets/models/biotech/textures/T_Decals.png"
const QUATERNIUS: String = "Quaternius Modular SciFi MegaKit, CC0"
const OWN: String = "eigen (tools/kit_build.gd)"
## Farbe der Schablonen-Schrift (gealterte, helle Farbe).
const PAINT: Color = Color(0.80, 0.78, 0.72)
const ATLAS_SEED: int = 31337

var m: Dictionary = {}
var _report: PackedStringArray = PackedStringArray()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MESH_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(KIT_DIR))
	for key: String in ["brushed_steel", "anthracite_paint", "bluegray_panel", "rubber", "hazard_stripes",
			"pipe_band_ochre", "pipe_band_bluegray", "pipe_band_graygreen", "glow_warm", "lamp_red", "screen_amber", "machine_panels"]:
		m[key] = load(MAT_DIR + key + ".tres")
	_pipes()
	_cable_duct()
	_cage_lamp()
	_emergency_light()
	_terminal_niche()
	_bulkhead_post()
	var regions: Dictionary = _decal_atlas()
	_library(regions)
	print("\n".join(_report))
	quit()


func _save(pm: ProcMesh, name: String) -> void:
	var mesh: ArrayMesh = pm.commit()
	var err: Error = ResourceSaver.save(mesh, MESH_DIR + name + ".res")
	_report.append("%-20s %5d Dreiecke  %s  %s" % [name, pm.triangle_count(), str(mesh.get_aabb().size), "ok" if err == OK else "FEHLER %d" % err])


# --- Eigene Teile ------------------------------------------------------------------

const PIPE_A_R: float = 0.065
const PIPE_B_R: float = 0.045
## Rohrmitten (x = Abstand zur Wand, y relativ zur Montagehöhe).
const PIPE_A: Vector2 = Vector2(0.12, 0.0)
const PIPE_B: Vector2 = Vector2(0.10, 0.17)


func _pipe_pair(b: ProcMesh, z0: float, z1: float) -> void:
	b.cylinder(m.pipe_band_ochre, Vector3(PIPE_A.x, PIPE_A.y, z0), Vector3(PIPE_A.x, PIPE_A.y, z1), PIPE_A_R, 10)
	b.cylinder(m.pipe_band_bluegray, Vector3(PIPE_B.x, PIPE_B.y, z0), Vector3(PIPE_B.x, PIPE_B.y, z1), PIPE_B_R, 8)


func _bracket(b: ProcMesh, z: float) -> void:
	b.box(m.anthracite_paint, Vector3(0.1, 0.08, z), Vector3(0.2, 0.34, 0.04), 0.008)


func _pipes() -> void:
	# Gerade: 1 m entlang Z, Halter an einem Ende (gekachelt: alle 1 m ein Halter).
	var s := ProcMesh.new()
	_pipe_pair(s, -0.5, 0.5)
	_bracket(s, -0.42)
	_save(s, "pipe_straight")
	# Ventil: gerades Stück mit Handrad am dicken Rohr.
	var v := ProcMesh.new()
	_pipe_pair(v, -0.5, 0.5)
	v.cylinder(m.brushed_steel, Vector3(PIPE_A.x, 0.0, -0.09), Vector3(PIPE_A.x, 0.0, 0.09), PIPE_A_R + 0.025, 12)
	v.cylinder(m.brushed_steel, Vector3(PIPE_A.x, 0.0, 0.0), Vector3(PIPE_A.x + 0.2, 0.0, 0.0), 0.015, 6)
	var wheel := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(PIPE_A.x + 0.2, 0.0, 0.0))
	v.ring(m.pipe_band_ochre, 0.09, 0.115, -0.012, 0.012, wheel, 16)
	_save(v, "pipe_valve")
	# T-Stück: Abzweig nach oben (in die Decke).
	var t := ProcMesh.new()
	_pipe_pair(t, -0.5, 0.5)
	t.cylinder(m.pipe_band_ochre, Vector3(PIPE_A.x, 0.0, 0.0), Vector3(PIPE_A.x, 0.8, 0.0), PIPE_A_R * 0.85, 10)
	t.cylinder(m.brushed_steel, Vector3(PIPE_A.x, -0.08, 0.0), Vector3(PIPE_A.x, 0.08, 0.0), PIPE_A_R + 0.02, 10)
	_save(t, "pipe_t")
	# Bogen (Innenecke): Wand A ist die Ebene x = 0, Wand B die Ebene z = 0, Raum bei +x/+z.
	# Läuft von z = 1 (an Wand A) nach x = 1 (an Wand B) um den Mittelpunkt (1, 1).
	var e := ProcMesh.new()
	for pipe: Array in [[PIPE_A, PIPE_A_R, m.pipe_band_ochre], [PIPE_B, PIPE_B_R, m.pipe_band_bluegray]]:
		var p: Vector2 = pipe[0]
		var rad: float = 1.0 - p.x
		var pts := PackedVector3Array()
		for i: int in 9:
			var a: float = PI + PI * 0.5 * float(i) / 8.0
			pts.append(Vector3(1.0 + cos(a) * rad, p.y, 1.0 + sin(a) * rad))
		e.hose(pipe[2] as Material, pts, pipe[1] as float, 10)
	_save(e, "pipe_bend")


func _cable_duct() -> void:
	# Kabelkanal: 1 m entlang Z, an der Wandkrone (y = 0 = Unterkante).
	var b := ProcMesh.new()
	b.box(m.anthracite_paint, Vector3(0.09, 0.06, 0.0), Vector3(0.18, 0.12, 1.0), 0.01)
	b.box(m.machine_panels, Vector3(0.181, 0.06, 0.0), Vector3(0.004, 0.08, 0.96), 0.0)
	for z: float in [-0.25, 0.25]:
		b.box(m.brushed_steel, Vector3(0.1, 0.06, z), Vector3(0.2, 0.14, 0.02), 0.004)
	_save(b, "cable_duct")


func _cage_lamp() -> void:
	# Käfiglampe an der Wand, Ursprung an der Wandfläche in Montagehöhe.
	var b := ProcMesh.new()
	b.box(m.anthracite_paint, Vector3(0.03, 0.0, 0.0), Vector3(0.06, 0.16, 0.3), 0.01)
	b.box(m.glow_warm, Vector3(0.1, 0.0, 0.0), Vector3(0.08, 0.08, 0.22), 0.02)
	for z: float in [-0.12, -0.04, 0.04, 0.12]:
		b.box(m.brushed_steel, Vector3(0.11, 0.0, z), Vector3(0.1, 0.12, 0.012), 0.0)
	b.box(m.brushed_steel, Vector3(0.155, 0.0, 0.0), Vector3(0.012, 0.12, 0.26), 0.0)
	_save(b, "cage_lamp")


func _emergency_light() -> void:
	var b := ProcMesh.new()
	b.box(m.anthracite_paint, Vector3(0.025, 0.0, 0.0), Vector3(0.05, 0.1, 0.18), 0.008)
	b.box(m.lamp_red, Vector3(0.065, 0.0, 0.0), Vector3(0.04, 0.06, 0.14), 0.01)
	_save(b, "emergency_light")


func _terminal_niche() -> void:
	# Nische mit Rahmen, schrägem Pult und Bildschirm; Ursprung am Boden an der Wandfläche.
	var b := ProcMesh.new()
	b.box(m.anthracite_paint, Vector3(0.06, 1.2, -0.45), Vector3(0.12, 1.4, 0.1), 0.015)
	b.box(m.anthracite_paint, Vector3(0.06, 1.2, 0.45), Vector3(0.12, 1.4, 0.1), 0.015)
	b.box(m.anthracite_paint, Vector3(0.06, 1.95, 0.0), Vector3(0.12, 0.1, 1.0), 0.015)
	b.box(m.bluegray_panel, Vector3(0.01, 1.3, 0.0), Vector3(0.02, 1.2, 0.8), 0.0)
	b.box(m.screen_amber, Vector3(0.025, 1.45, 0.0), Vector3(0.01, 0.42, 0.62), 0.0)
	var desk := Transform3D(Basis(Vector3.BACK, deg_to_rad(-20.0)), Vector3(0.18, 0.95, 0.0))
	b.box(m.bluegray_panel, Vector3.ZERO, Vector3(0.36, 0.05, 0.8), 0.01, desk)
	for i: int in 4:
		b.box(m.rubber, Vector3(0.02, 0.03, -0.24 + i * 0.16), Vector3(0.08, 0.02, 0.08), 0.005, desk)
	_save(b, "terminal_niche")


func _bulkhead_post() -> void:
	# Schott-Pfosten (Rahmen, Blatt bleibt die Tür): 1 m hoch, 1 m tief, wird auf Maß gestreckt.
	var b := ProcMesh.new()
	b.box(m.anthracite_paint, Vector3(0.0, 0.5, 0.0), Vector3(0.26, 1.0, 1.0), 0.03)
	b.box(m.hazard_stripes, Vector3(0.0, 0.5, 0.505), Vector3(0.14, 0.9, 0.01), 0.0)
	b.box(m.hazard_stripes, Vector3(0.0, 0.5, -0.505), Vector3(0.14, 0.9, 0.01), 0.0)
	for y: float in [0.15, 0.85]:
		b.box(m.brushed_steel, Vector3(0.0, y, 0.0), Vector3(0.3, 0.04, 1.02), 0.005)
	_save(b, "bulkhead_frame")


# --- Decal-Atlas -------------------------------------------------------------------

func _decal_atlas() -> Dictionary:
	var atlas: Image = Image.create_empty(ATLAS_SIZE, ATLAS_SIZE, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))
	var src: Image = Image.load_from_file(ProjectSettings.globalize_path(SOURCE_DECALS))
	src.convert(Image.FORMAT_RGBA8)
	var regions: Dictionary = {}
	# Schablonen aus dem CC0-Blatt (Quell-Pixel), weiß auf schwarz -> Alpha.
	var stencils: Array = [
		["sign_caution", Rect2i(41, 631, 947, 357), Rect2i(0, 0, 1024, 256)],
		["sign_warning", Rect2i(57, 1178, 945, 356), Rect2i(1024, 0, 1024, 256)],
		["sign_authorized", Rect2i(57, 1019, 939, 120), Rect2i(0, 256, 1024, 128)],
		["sign_unlock", Rect2i(1542, 1785, 388, 109), Rect2i(1024, 256, 512, 128)],
		["stripes_white", Rect2i(1568, 616, 365, 98), Rect2i(1536, 256, 512, 128)],
		["arrows", Rect2i(1226, 1734, 218, 150), Rect2i(1024, 384, 256, 128)],
		["warning_icon", Rect2i(1633, 1164, 214, 207), Rect2i(1280, 384, 128, 128)],
		["cross", Rect2i(1671, 1408, 130, 122), Rect2i(1408, 384, 128, 128)],
		["logo", Rect2i(41, 52, 771, 460), Rect2i(0, 512, 512, 512)],
		["digits", Rect2i(960, 55, 985, 130), Rect2i(0, 1536, 1024, 128)],
		["letters", Rect2i(960, 215, 540, 130), Rect2i(1024, 1536, 512, 128)],
	]
	for s: Array in stencils:
		var cell: Rect2i = s[2]
		var used: Rect2i = _blit_mask(atlas, src, s[1] as Rect2i, cell, PAINT)
		regions[s[0]] = _uv(used)
	var rng := RandomNumberGenerator.new()
	rng.seed = ATLAS_SEED
	regions["hazard"] = _uv(_hazard(atlas, Rect2i(0, 384, 1024, 128)))
	regions["oil"] = _uv(_blobs(atlas, Rect2i(512, 512, 512, 512), rng, Color(0.06, 0.05, 0.04), 0.85, 14, 0.0))
	regions["blood"] = _uv(_blobs(atlas, Rect2i(1024, 512, 512, 512), rng, Color(0.28, 0.03, 0.02), 0.92, 18, 0.6))
	regions["slime"] = _uv(_blobs(atlas, Rect2i(1536, 512, 512, 512), rng, Color(0.42, 0.45, 0.2), 0.7, 10, 1.0))
	regions["scratches"] = _uv(_scratches(atlas, Rect2i(0, 1024, 512, 512), rng))
	regions["grime"] = _uv(_blobs(atlas, Rect2i(512, 1024, 512, 512), rng, Color(0.1, 0.09, 0.08), 0.5, 26, 0.0))
	regions["drag_marks"] = _uv(_drag(atlas, Rect2i(1024, 1024, 1024, 512), rng))
	var err: Error = atlas.save_png(ProjectSettings.globalize_path(ATLAS_PATH))
	_report.append("decal_atlas %dx%d, %d Bereiche  %s" % [ATLAS_SIZE, ATLAS_SIZE, regions.size(), "ok" if err == OK else "FEHLER %d" % err])
	return regions


func _uv(r: Rect2i) -> Rect2:
	return Rect2(Vector2(r.position) / ATLAS_SIZE, Vector2(r.size) / ATLAS_SIZE)


## Schablone seitenrichtig einpassen; Helligkeit wird Alpha, Farbe ist `paint`.
func _blit_mask(atlas: Image, src: Image, from: Rect2i, cell: Rect2i, paint: Color) -> Rect2i:
	var part: Image = src.get_region(from)
	var k: float = minf(float(cell.size.x) / from.size.x, float(cell.size.y) / from.size.y)
	var size := Vector2i(maxi(1, int(from.size.x * k)), maxi(1, int(from.size.y * k)))
	part.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var at: Vector2i = cell.position + (cell.size - size) / 2
	for y: int in size.y:
		for x: int in size.x:
			var px: Color = part.get_pixel(x, y)
			var a: float = px.a * px.get_luminance()
			atlas.set_pixel(at.x + x, at.y + y, Color(paint.r, paint.g, paint.b, clampf(a * 1.1, 0.0, 1.0)))
	return Rect2i(at, size)


func _hazard(atlas: Image, cell: Rect2i) -> Rect2i:
	var p: ArtPalette = ArtPalette.current()
	var yellow: Color = p.hazard_yellow
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			var band: bool = posmod(x + y, 128) < 64
			atlas.set_pixel(cell.position.x + x, cell.position.y + y, yellow if band else p.hazard_black)
	return cell


## Weiche Flecken aus überlagerten Kreisen; `drip` > 0 zieht Tropfspuren nach unten.
func _blobs(atlas: Image, cell: Rect2i, rng: RandomNumberGenerator, color: Color, alpha: float, count: int, drip: float) -> Rect2i:
	var field := PackedFloat32Array()
	field.resize(cell.size.x * cell.size.y)
	var c := Vector2(cell.size) * 0.5
	for i: int in count:
		var r: float = rng.randf_range(0.06, 0.2) * cell.size.x
		var p: Vector2 = c + Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25)) * Vector2(cell.size)
		_disc(field, cell.size, p, r)
		if drip > 0.0 and rng.randf() < drip:
			var steps: int = rng.randi_range(6, 16)
			for k: int in steps:
				_disc(field, cell.size, p + Vector2(rng.randf_range(-3, 3), r * 0.6 + k * 9.0), maxf(3.0, r * 0.18 * (1.0 - float(k) / steps)))
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			var v: float = field[y * cell.size.x + x]
			if v <= 0.0:
				continue
			var noise: float = 0.85 + 0.15 * sin(x * 0.37 + y * 0.21) * cos(x * 0.13 - y * 0.29)
			atlas.set_pixel(cell.position.x + x, cell.position.y + y, Color(color.r * noise, color.g * noise, color.b * noise, clampf(v, 0.0, 1.0) * alpha))
	return cell


func _disc(field: PackedFloat32Array, size: Vector2i, p: Vector2, r: float) -> void:
	for y: int in range(maxi(0, int(p.y - r)), mini(size.y, int(p.y + r) + 1)):
		for x: int in range(maxi(0, int(p.x - r)), mini(size.x, int(p.x + r) + 1)):
			var d: float = Vector2(x, y).distance_to(p) / r
			if d < 1.0:
				var i: int = y * size.x + x
				field[i] = maxf(field[i], smoothstep(1.0, 0.6, d))


func _scratches(atlas: Image, cell: Rect2i, rng: RandomNumberGenerator) -> Rect2i:
	for i: int in 40:
		var a := Vector2(rng.randf_range(20, cell.size.x - 20), rng.randf_range(20, cell.size.y - 20))
		var dir := Vector2.from_angle(rng.randf_range(-0.5, 0.5) + (PI * 0.25 if i % 2 == 0 else -PI * 0.2))
		var length: float = rng.randf_range(40, 220)
		for t: int in int(length):
			var p: Vector2i = Vector2i(a + dir * t)
			if Rect2i(Vector2i.ZERO, cell.size).has_point(p):
				atlas.set_pixel(cell.position.x + p.x, cell.position.y + p.y, Color(0.7, 0.7, 0.68, 0.55 * (1.0 - float(t) / length)))
	return cell


func _drag(atlas: Image, cell: Rect2i, rng: RandomNumberGenerator) -> Rect2i:
	for lane: int in 4:
		var y0: float = cell.size.y * (0.3 + lane * 0.12) + rng.randf_range(-8, 8)
		var w: float = rng.randf_range(6, 16)
		for x: int in cell.size.x:
			var fade: float = 1.0 - float(x) / cell.size.x
			var yc: float = y0 + sin(x * 0.01 + lane) * 10.0
			for y: int in range(int(yc - w), int(yc + w)):
				if y < 0 or y >= cell.size.y:
					continue
				var a: float = (1.0 - absf(y - yc) / w) * fade * (0.6 + 0.4 * sin(x * 0.05 + lane * 2.0))
				atlas.set_pixel(cell.position.x + x, cell.position.y + y, Color(0.25, 0.03, 0.02, clampf(a, 0.0, 0.85)))
	return cell


# --- Bibliothek --------------------------------------------------------------------

func _part(id: StringName, cat: KitPart.Category, src: String, length: float, height: float, stretch: bool = true) -> KitPart:
	var p := KitPart.new()
	p.id = id
	p.category = cat
	if src.begins_with("mesh:"):
		p.mesh = load(MESH_DIR + src.substr(5) + ".res") as Mesh
		p.source = OWN
	else:
		p.scene = load(MEGA + src + ".gltf") as PackedScene
		p.source = QUATERNIUS
	p.native_length = length
	p.native_height = height
	p.stretch_height = stretch
	return p


func _style(walls: Array, weights: Array, floor: StringName, tint: Color, protrusion: float,
		pipes: bool, duct: bool, decals: Array) -> KitStyle:
	var s := KitStyle.new()
	s.wall_parts.assign(walls)
	s.wall_weights = PackedFloat32Array(weights)
	s.floor_part = floor
	s.tint = tint
	s.protrusion = protrusion
	s.pipes = pipes
	s.cable_duct = duct
	s.decals = PackedStringArray(decals)
	return s


func _library(regions: Dictionary) -> void:
	var C := KitPart.Category
	var lib := KitLibrary.new()
	lib.parts.assign([
		# Wände (5 Ausführungen + Schaden), Ecken, Wandende
		_part(&"wall_plain", C.WALL, "WallAstra_Straight_Flat", 4.0, 3.0),
		_part(&"wall_panel", C.WALL, "WallAstra_Straight", 4.0, 3.03),
		_part(&"wall_pipes", C.WALL, "WallBand_Straight", 4.0, 3.0),
		_part(&"wall_vent", C.WALL, "WallAstra_Straight_Divided", 4.0, 3.03),
		_part(&"wall_window", C.WALL, "WallAstra_Straight_Window", 4.0, 3.0),
		_part(&"wall_window_frame", C.WALL, "WallWindow_Straight", 4.0, 3.19),
		_part(&"wall_damaged", C.WALL, "WallBand_Straight_Broken", 4.0, 3.0),
		_part(&"corner_inner", C.CORNER_INNER, "Column_Simple", 1.0, 5.0),
		_part(&"corner_outer", C.CORNER_OUTER, "Column_Astra", 1.0, 3.03),
		_part(&"wall_end", C.WALL_END, "Column_Round", 1.0, 5.0),
		# Schott: Rahmen eigen, Blatt = Tür-Szene
		_part(&"bulkhead_frame", C.BULKHEAD_FRAME, "mesh:bulkhead_frame", 1.0, 1.0),
		_part(&"bulkhead_frame_large", C.BULKHEAD_FRAME, "Door_Frame_Square", 4.85, 5.0),
		# Böden (glatt, Riffelblech, Gitterrost, Platten) und Bodenrand
		_part(&"floor_plain", C.FLOOR, "Platform_Simple", 4.0, 0.0, false),
		_part(&"floor_checker", C.FLOOR, "Platform_Metal", 4.0, 0.0, false),
		_part(&"floor_grate", C.FLOOR, "Platform_Squares", 4.0, 0.0, false),
		_part(&"floor_plates", C.FLOOR, "Platform_3Plates", 4.0, 0.0, false),
		_part(&"floor_dark", C.FLOOR, "Platform_DarkPlates", 4.0, 0.0, false),
		_part(&"floor_edge", C.FLOOR_EDGE, "BottomMetal_Straight", 4.0, 0.0, false),
		_part(&"floor_vent", C.FLOOR_VENT, "Prop_Vent_Big", 2.0, 0.0, false),
		# Rohre, Kabelkanal, Lampen, Terminal
		_part(&"pipe_straight", C.PIPE, "mesh:pipe_straight", 1.0, 0.0, false),
		_part(&"pipe_bend", C.PIPE, "mesh:pipe_bend", 1.0, 0.0, false),
		_part(&"pipe_t", C.PIPE, "mesh:pipe_t", 1.0, 0.0, false),
		_part(&"pipe_valve", C.PIPE, "mesh:pipe_valve", 1.0, 0.0, false),
		_part(&"cable_duct", C.CABLE_DUCT, "mesh:cable_duct", 1.0, 0.0, false),
		_part(&"cage_lamp", C.LAMP, "mesh:cage_lamp", 0.3, 0.0, false),
		_part(&"emergency_light", C.EMERGENCY_LIGHT, "mesh:emergency_light", 0.2, 0.0, false),
		_part(&"terminal_niche", C.TERMINAL_NICHE, "mesh:terminal_niche", 1.0, 0.0, false),
	])
	var p: ArtPalette = ArtPalette.current()
	var none := Color(0, 0, 0, 0)
	lib.styles = {
		# Bestehende Sektionen (Art Direction 2.3)
		"medbay": _style([&"wall_vent", &"wall_plain", &"wall_window"], [3, 2, 1], &"", p.medbay_plastic, 0.44, false, false, ["sign_caution", "scratches"]),
		"engineering": _style([&"wall_panel", &"wall_pipes", &"wall_damaged"], [3, 3, 1], &"floor_checker", none, 0.44, true, true, ["oil", "oil", "hazard", "sign_warning"]),
		"pod_deck": _style([&"wall_panel", &"wall_plain"], [2, 1], &"floor_plates", none, 0.44, false, true, ["hazard", "arrows", "sign_warning"]),
		# Neue Sätze (Generator)
		"bridge": _style([&"wall_window", &"wall_panel", &"wall_plain"], [2, 2, 1], &"floor_dark", none, 0.3, false, true, ["logo", "sign_authorized"]),
		"reactor_core": _style([&"wall_pipes", &"wall_panel", &"wall_damaged"], [3, 2, 1], &"floor_grate", none, 0.44, true, true, ["hazard", "sign_warning", "warning_icon", "oil"]),
		"research_lab": _style([&"wall_vent", &"wall_window_frame", &"wall_plain"], [2, 1, 2], &"floor_plain", p.medbay_plastic, 0.3, false, false, ["sign_caution", "slime"]),
		"crew_quarters": _style([&"wall_plain", &"wall_panel"], [3, 1], &"floor_plain", none, 0.3, false, false, ["scratches", "grime"]),
		"hangar": _style([&"wall_panel", &"wall_damaged", &"wall_pipes"], [3, 1, 1], &"floor_checker", none, 0.44, true, false, ["hazard", "arrows", "oil", "digits"]),
		"hydroponics": _style([&"wall_window_frame", &"wall_vent"], [1, 2], &"floor_grate", none, 0.3, true, false, ["slime", "grime"]),
		"life_support": _style([&"wall_pipes", &"wall_vent"], [2, 2], &"floor_grate", none, 0.44, true, true, ["sign_warning", "grime"]),
		"airlock": _style([&"wall_panel", &"wall_plain"], [1, 1], &"floor_checker", none, 0.3, false, false, ["hazard", "sign_warning", "sign_unlock"]),
		# Korridore
		"corridor": _style([&"wall_pipes", &"wall_panel", &"wall_plain"], [2, 2, 1], &"", none, 0.25, false, true, ["arrows", "stripes_white", "scratches"]),
	}
	lib.default_style = _style([&"wall_panel", &"wall_plain"], [1, 1], &"", none, 0.3, false, false, ["grime"])
	var atlas := DecalAtlas.new()
	atlas.texture = load(ATLAS_PATH) as Texture2D if ResourceLoader.exists(ATLAS_PATH) else null
	atlas.regions = regions
	atlas.tints = {"sign_caution": Color(0.95, 0.85, 0.55), "sign_warning": Color(0.95, 0.55, 0.45)}
	lib.decal_atlas = atlas
	var err: Error = ResourceSaver.save(lib, KIT_DIR + "kit_library.tres")
	_report.append("kit_library: %d Teile, %d Varianten  %s" % [lib.parts.size(), lib.styles.size(), "ok" if err == OK else "FEHLER %d" % err])
