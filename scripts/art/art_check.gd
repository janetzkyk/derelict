class_name ArtCheck
extends RefCounted
## Prüft alle Texturen und Modelle, die der Slice benutzt, gegen die ArtBudgets (AP-02):
## Texturgröße je Kategorie, VRAM-Kompression und Mipmaps (3D), Dreiecke je Modell,
## geschätzter Texturspeicher. Die Abhängigkeiten werden rekursiv ab den Wurzel-Szenen
## gesammelt, so zählt nur, was der Slice wirklich lädt.
## Benutzt von `--test=art` (Bericht nach docs/) und tools/art_check_tool.gd (Editor).

## Wurzeln des Slice (main.tscn lädt zusätzlich die Phase-1-Graubox, die nicht geprüft wird).
const ROOTS: PackedStringArray = [
	"res://scenes/levels/slice/slice_level.tscn",
	"res://scenes/player/player.tscn",
	"res://scenes/enemies/alien/alien.tscn",
	"res://scenes/ui/hud.tscn",
	"res://scenes/fx/jumpscare.tscn",
	"res://scenes/ui/main_menu.tscn",
	# Phase 3a: Raum-Baukasten und Deck-Karte (P3-01)
	"res://resources/art/kit/kit_library.tres",
	"res://scenes/levels/ship/deck_level.tscn",
]
const TEXTURE_EXTENSIONS: PackedStringArray = ["png", "jpg", "jpeg", "tga", "webp", "exr", "hdr", "bmp", "svg"]
const MODEL_EXTENSIONS: PackedStringArray = ["glb", "gltf", "fbx", "obj", "blend"]
const SCENE_EXTENSIONS: PackedStringArray = ["tscn", "scn"]
## Import-Modus „VRAM komprimiert" (CompressedTexture2D).
const COMPRESS_VRAM: int = 2
const BYTES_PER_MB: float = 1048576.0
## Mipmaps vergrößern den Speicher um ein Drittel.
const MIPMAP_FACTOR: float = 4.0 / 3.0
## Byte pro Pixel: VRAM (BC7/DXT5 ≈ 1), sonst RGBA8.
const BYTES_VRAM: float = 1.0
const BYTES_RAW: float = 4.0


## Ergebnis: {"violations": Array[String], "textures": int, "models": int, "texture_mb": float, "lines": Array[String]}
static func run(budgets: ArtBudgets, roots: PackedStringArray = ROOTS) -> Dictionary:
	var deps: PackedStringArray = collect_dependencies(roots)
	var violations: Array[String] = []
	var lines: Array[String] = []
	var texture_bytes: float = 0.0
	var textures: int = 0
	var models: int = 0
	for path: String in deps:
		var ext: String = path.get_extension().to_lower()
		if TEXTURE_EXTENSIONS.has(ext):
			var category: String = budgets.texture_category(path)
			if category == "ignore":
				continue
			textures += 1
			texture_bytes += _check_texture(budgets, path, category, violations, lines)
		elif MODEL_EXTENSIONS.has(ext) or (SCENE_EXTENSIONS.has(ext) and budgets.mesh_category(path) != ""):
			models += 1
			_check_model(budgets, path, violations, lines)
	var mb: float = texture_bytes / BYTES_PER_MB
	if mb > budgets.texture_memory_mb:
		violations.append("Texturspeicher %.0f MB > %.0f MB" % [mb, budgets.texture_memory_mb])
	return {"violations": violations, "textures": textures, "models": models, "texture_mb": mb, "lines": lines}


## Alle Dateien, von denen die Wurzeln (rekursiv) abhängen.
static func collect_dependencies(roots: PackedStringArray) -> PackedStringArray:
	var seen: Dictionary = {}
	var stack: Array[String] = []
	for r: String in roots:
		stack.append(r)
	while not stack.is_empty():
		var path: String = stack.pop_back()
		if seen.has(path) or not ResourceLoader.exists(path):
			continue
		seen[path] = true
		for dep: String in ResourceLoader.get_dependencies(path):
			var dep_path: String = dep.get_slice("::", 2) if dep.contains("::") else dep
			if dep_path.begins_with("uid://"):
				var id: int = ResourceUID.text_to_id(dep_path)
				dep_path = ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
			if dep_path != "" and not seen.has(dep_path):
				stack.append(dep_path)
	var out := PackedStringArray(seen.keys())
	out.sort()
	return out


## Schreibt den Bericht als Markdown.
static func write_report(result: Dictionary, path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	var violations: Array = result["violations"]
	file.store_line("# Art-Check (AP-02)")
	file.store_line("")
	file.store_line("Automatisch erzeugt von `--test=art` (ArtCheck, Budgets: `res://resources/art/budgets.tres`).")
	file.store_line("")
	file.store_line("- Texturen geprüft: %d" % int(result["textures"]))
	file.store_line("- Modelle geprüft: %d" % int(result["models"]))
	file.store_line("- Geschätzter Texturspeicher: %.0f MB" % float(result["texture_mb"]))
	file.store_line("- Verstöße: %d" % violations.size())
	file.store_line("")
	file.store_line("## Verstöße")
	file.store_line("")
	if violations.is_empty():
		file.store_line("Keine.")
	for v: Variant in violations:
		file.store_line("- " + String(v))
	file.store_line("")
	file.store_line("## Alle geprüften Dateien")
	file.store_line("")
	for l: Variant in result["lines"]:
		file.store_line("- " + String(l))
	file.close()


static func _check_texture(budgets: ArtBudgets, path: String, category: String, violations: Array[String], lines: Array[String]) -> float:
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return 0.0
	for prefix: String in budgets.hero_large_prefixes:
		if path.begins_with(prefix):
			category = "hero_large"
	var w: int = tex.get_width()
	var h: int = tex.get_height()
	var limit: int = budgets.texture_limit(category)
	var import := ConfigFile.new()
	var vram: bool = false
	var mipmaps: bool = false
	if import.load(path + ".import") == OK:
		vram = int(import.get_value("params", "compress/mode", 0)) == COMPRESS_VRAM
		mipmaps = bool(import.get_value("params", "mipmaps/generate", false))
	lines.append("%s  %dx%d  [%s, max %d]%s%s" % [path, w, h, category, limit, "" if vram else "  ohne VRAM-Kompression", "" if mipmaps else "  ohne Mipmaps"])
	if maxi(w, h) > limit:
		violations.append("Textur zu groß: %s %dx%d (Kategorie %s, max %d)" % [path, w, h, category, limit])
	if not vram and category != "decal":
		violations.append("Textur nicht VRAM-komprimiert: %s" % path)
	if not mipmaps and category != "decal":
		violations.append("Textur ohne Mipmaps: %s" % path)
	return float(w * h) * (BYTES_VRAM if vram else BYTES_RAW) * (MIPMAP_FACTOR if mipmaps else 1.0)


static func _check_model(budgets: ArtBudgets, path: String, violations: Array[String], lines: Array[String]) -> void:
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return
	var root: Node = scene.instantiate()
	var tris: int = 0
	var bounds := AABB()
	var first: bool = true
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for node: Node in meshes:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh == null:
			continue
		tris += triangle_count(mi.mesh)
		var box: AABB = _relative_transform(root, mi) * mi.mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	root.free()
	var category: String = budgets.mesh_category(path)
	if category == "":
		category = "small_prop" if bounds.get_longest_axis_size() < budgets.small_prop_extent else "medium_prop"
	var limit: int = budgets.triangle_limit(category)
	lines.append("%s  %d Dreiecke  [%s, max %d]" % [path, tris, category, limit])
	if tris > limit:
		violations.append("Modell über Budget: %s %d Dreiecke (Kategorie %s, max %d)" % [path, tris, category, limit])


static func triangle_count(mesh: Mesh) -> int:
	var tris: int = 0
	for s: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		if indices != null and (indices as PackedInt32Array).size() > 0:
			tris += (indices as PackedInt32Array).size() / 3
		else:
			tris += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return tris


static func _relative_transform(root: Node, node: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
