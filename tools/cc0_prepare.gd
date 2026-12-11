extends SceneTree
## Bereitet die heruntergeladenen CC0-Assets für die Art Direction auf (Art-Stil finalisieren, 2026-12-11).
## Aufruf: godot --headless --path . --script res://tools/cc0_prepare.gd
## 1. Albedo-Texturen der Materialien entsättigen und auf den Palettenton ziehen (Art Direction 3.1):
##    Helligkeitsverlauf bleibt, Mittelwert = Zielfarbe, Werte zwischen ALBEDO_MIN und ALBEDO_MAX.
## 2. Leaking-Decals (ambientCG liefert nur eine graue Maske ohne Alpha) in Decals mit Alpha umrechnen.
## 3. Dreiecke, Größe und Materialnamen aller Poly-Haven-Modelle ausgeben (Budget-Prüfung).

const ALBEDO_MIN: float = 0.102  # ca. #1A1A1A
const ALBEDO_MAX: float = 0.784  # ca. #C8C8C8
const JPG_QUALITY: float = 0.9
## Decal: Deckkraft = (1 - Helligkeit) * Verstärkung (die Maske ist sehr hell).
const DECAL_GAIN: float = 4.0
const DECAL_COLOR: Color = Color(0.16, 0.14, 0.11)

## [Quelle, Ziel, Zielfarbe]
const MATERIALS: Array[Array] = [
	["res://assets/materials/DiamondPlate001/DiamondPlate001_1K-JPG_Color.jpg", "res://assets/materials/DiamondPlate001/DiamondPlate001_palette_albedo.jpg", Color("5E6266")],
	["res://assets/materials/MetalWalkway004/MetalWalkway004_1K-JPG_Color.jpg", "res://assets/materials/MetalWalkway004/MetalWalkway004_palette_albedo.png", Color("5E6266"), "res://assets/materials/MetalWalkway004/MetalWalkway004_1K-JPG_Opacity.jpg"],
	["res://assets/materials/PaintedMetal004/PaintedMetal004_1K-JPG_Color.jpg", "res://assets/materials/PaintedMetal004/PaintedMetal004_palette_albedo.jpg", Color("2B2D30")],
	["res://assets/materials/Rubber004/Rubber004_1K-JPG_Color.jpg", "res://assets/materials/Rubber004/Rubber004_palette_albedo.jpg", Color("1E1F21")],
	["res://assets/materials/Tiles133A/Tiles133A_1K-JPG_Color.jpg", "res://assets/materials/Tiles133A/Tiles133A_palette_albedo.jpg", Color("9A978E")],
	["res://assets/materials/blue_metal_plate/blue_metal_plate_diff_1k.jpg", "res://assets/materials/blue_metal_plate/blue_metal_plate_palette_albedo.jpg", Color("4A5560")],
]
const DECALS: PackedStringArray = ["Leaking012A", "Leaking016A", "Leaking019A"]
const MODEL_DIR: String = "res://assets/models/polyhaven/"


func _init() -> void:
	for entry: Array in MATERIALS:
		_palette_albedo(entry[0], entry[1], entry[2], entry[3] if entry.size() > 3 else "")
	for id: String in DECALS:
		_decal(id)
	_report_models()
	quit()


## `opacity_src` (optional): Graustufen-Deckkraft, landet im Alpha-Kanal (Ziel dann PNG).
func _palette_albedo(src: String, dst: String, target: Color, opacity_src: String) -> void:
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(src))
	if img == null:
		push_error("Fehlt: " + src)
		return
	var opacity: Image = null
	if opacity_src != "":
		opacity = Image.load_from_file(ProjectSettings.globalize_path(opacity_src))
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	# Mittelwert nur über sichtbare Pixel (Gitterrost: Lücken zählen nicht).
	var total: float = 0.0
	var weight: float = 0.0
	for y: int in h:
		for x: int in w:
			var a: float = opacity.get_pixel(x, y).r if opacity != null else 1.0
			total += img.get_pixel(x, y).get_luminance() * a
			weight += a
	var mean: float = maxf(total / maxf(weight, 1.0), 0.001)
	for y: int in h:
		for x: int in w:
			var k: float = img.get_pixel(x, y).get_luminance() / mean
			img.set_pixel(x, y, Color(
				clampf(target.r * k, ALBEDO_MIN, ALBEDO_MAX),
				clampf(target.g * k, ALBEDO_MIN, ALBEDO_MAX),
				clampf(target.b * k, ALBEDO_MIN, ALBEDO_MAX),
				opacity.get_pixel(x, y).r if opacity != null else 1.0))
	if opacity != null:
		img.save_png(ProjectSettings.globalize_path(dst))
	else:
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg(ProjectSettings.globalize_path(dst), JPG_QUALITY)
	print("Albedo %s  Mittel %.2f -> %s" % [dst, mean, target.to_html(false)])


func _decal(id: String) -> void:
	var src: String = "res://assets/decals/ambientcg/%s/%s_1K-PNG_Color.png" % [id, id]
	var dst: String = "res://assets/decals/ambientcg/%s/%s_decal.png" % [id, id.to_lower()]
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(src))
	if img == null:
		push_error("Fehlt: " + src)
		return
	img.convert(Image.FORMAT_RGBA8)
	for y: int in img.get_height():
		for x: int in img.get_width():
			var a: float = clampf((1.0 - img.get_pixel(x, y).get_luminance()) * DECAL_GAIN, 0.0, 1.0)
			img.set_pixel(x, y, Color(DECAL_COLOR, a))
	img.save_png(ProjectSettings.globalize_path(dst))
	print("Decal " + dst)


func _report_models() -> void:
	var dir := DirAccess.open(MODEL_DIR)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		var gltf: String = ""
		for f: String in DirAccess.get_files_at(MODEL_DIR + sub):
			if f.ends_with(".gltf") or f.ends_with(".glb"):
				gltf = MODEL_DIR + sub + "/" + f
		var scene: PackedScene = load(gltf) as PackedScene
		if scene == null:
			print("MODELL %s nicht ladbar" % sub)
			continue
		var root: Node = scene.instantiate()
		var tris: int = 0
		var bounds := AABB()
		var first: bool = true
		var mats: PackedStringArray = []
		for n: Node in root.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			if mi.mesh == null:
				continue
			tris += ArtCheck.triangle_count(mi.mesh)
			var box: AABB = mi.global_transform * mi.mesh.get_aabb() if mi.is_inside_tree() else _xf(root, mi) * mi.mesh.get_aabb()
			bounds = box if first else bounds.merge(box)
			first = false
			for s: int in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(s)
				mats.append("%s/%s" % [mi.name, m.resource_name if m != null else "?"])
		root.free()
		print("MODELL %s  %d Dreiecke  Größe %s  Materialien %s" % [sub, tris, str(bounds.size), ", ".join(mats)])


func _xf(root: Node, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf
