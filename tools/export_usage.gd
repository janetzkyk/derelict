extends SceneTree
## Ermittelt, welche Dateien der Asset-Kits das Spiel wirklich braucht, und schreibt einen
## Ausschlussfilter für den Export (ungenutzte Kit-Dateien bleiben im Projekt, kommen aber
## nicht in die EXE). Aufruf: godot --headless --path . --script res://tools/export_usage.gd
## Wurzeln = alle Szenen/Resources/Skripte/Shader außerhalb der Kit-Ordner (also alles, was
## das Spiel selbst lädt, auch per Pfad-String). Davon rekursiv alle Abhängigkeiten.
## Ausgabe: docs/EXPORT_USAGE.md und res://tools/export_exclude.txt (für export_presets.cfg).

## Ordner, aus denen ungenutzte Dateien ausgeschlossen werden dürfen.
const CANDIDATE_DIRS: PackedStringArray = [
	"res://assets/Sci-Fi_Starter_Kit/",
	"res://assets/Vefects/",
	"res://assets/models/",
	"res://assets/materials/",
]
## Ordner, die nie Wurzeln sind (Rohpakete sind ohnehin ausgeschlossen, Tools ebenso).
const SKIP_ROOT_DIRS: PackedStringArray = [
	"res://.godot/", "res://build/", "res://tools/", "res://assets/Easy Animated Enemy Pack",
	"res://assets/Modular SciFi MegaKit", "res://assets/SciFi Essentials/",
	"res://assets/Universal Animation Library", "res://assets/Universal Base Characters",
]
const ROOT_EXTENSIONS: PackedStringArray = ["tscn", "tres", "gd", "gdshader", "gdshaderinc", "res", "json", "cfg"]
## Nur diese (großen) Dateitypen werden ausgeschlossen; Skripte/Shader bleiben immer drin.
const EXCLUDABLE_EXTENSIONS: PackedStringArray = [
	"png", "jpg", "jpeg", "tga", "webp", "exr", "hdr", "bmp", "glb", "gltf", "fbx", "obj", "bin",
	"tscn", "tres", "res", "material", "mesh", "blend", "wav", "ogg", "mp3",
]
const REPORT_PATH: String = "res://docs/EXPORT_USAGE.md"
const FILTER_PATH: String = "res://tools/export_exclude.txt"


func _init() -> void:
	var all_files: PackedStringArray = []
	_collect("res://", all_files)
	var roots: PackedStringArray = []
	for f: String in all_files:
		if _in_any(f, CANDIDATE_DIRS) or _in_any(f, SKIP_ROOT_DIRS):
			continue
		if ROOT_EXTENSIONS.has(f.get_extension().to_lower()):
			roots.append(f)
	var used: Dictionary = _closure(roots)
	# Pfad-Strings in Skripten: jede erwähnte res://-Datei zählt als genutzt.
	for f: String in roots:
		if f.get_extension() == "gd":
			var text: String = FileAccess.get_file_as_string(f)
			for candidate: String in all_files:
				if _in_any(candidate, CANDIDATE_DIRS) and text.contains(candidate):
					used.merge(_closure(PackedStringArray([candidate])))
	var excluded: PackedStringArray = []
	var kept_bytes: int = 0
	var excluded_bytes: int = 0
	var per_dir: Dictionary = {}
	for f: String in all_files:
		if not _in_any(f, CANDIDATE_DIRS):
			continue
		var size: int = _size(f)
		var top: String = _top_dir(f)
		var stats: Array = per_dir.get(top, [0, 0, 0, 0])
		if used.has(f) or not EXCLUDABLE_EXTENSIONS.has(f.get_extension().to_lower()):
			kept_bytes += size
			stats[0] += 1
			stats[1] += size
		else:
			excluded.append(f.trim_prefix("res://"))
			excluded_bytes += size
			stats[2] += 1
			stats[3] += size
		per_dir[top] = stats
	var filter_file: FileAccess = FileAccess.open(FILTER_PATH, FileAccess.WRITE)
	filter_file.store_string(", ".join(excluded))
	filter_file.close()
	var report: FileAccess = FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	report.store_line("# Export: genutzte und ausgeschlossene Kit-Dateien")
	report.store_line("")
	report.store_line("Automatisch erzeugt von `tools/export_usage.gd` (%d Wurzeln, %d genutzte Dateien)." % [roots.size(), used.size()])
	report.store_line("Ausgeschlossen werden nur ungenutzte Dateien in: " + ", ".join(CANDIDATE_DIRS) + ". Die Dateien bleiben im Projekt.")
	report.store_line("")
	report.store_line("| Ordner | behalten | MB | ausgeschlossen | MB |")
	report.store_line("| --- | ---: | ---: | ---: | ---: |")
	var keys: Array = per_dir.keys()
	keys.sort()
	for k: Variant in keys:
		var s: Array = per_dir[k]
		report.store_line("| `%s` | %d | %.1f | %d | %.1f |" % [k, s[0], s[1] / 1048576.0, s[2], s[3] / 1048576.0])
	report.store_line("")
	report.store_line("Quelldateien gesamt: behalten %.1f MB, ausgeschlossen %.1f MB." % [kept_bytes / 1048576.0, excluded_bytes / 1048576.0])
	report.close()
	print("Wurzeln %d, genutzt %d, ausgeschlossen %d Dateien (%.1f MB Quellen), behalten %.1f MB" % [roots.size(), used.size(), excluded.size(), excluded_bytes / 1048576.0, kept_bytes / 1048576.0])
	quit()


func _closure(roots: PackedStringArray) -> Dictionary:
	var seen: Dictionary = {}
	var stack: Array[String] = []
	for r: String in roots:
		stack.append(r)
	while not stack.is_empty():
		var path: String = stack.pop_back()
		if seen.has(path):
			continue
		seen[path] = true
		if not ResourceLoader.exists(path):
			continue
		for dep: String in ResourceLoader.get_dependencies(path):
			var dep_path: String = dep.get_slice("::", 2) if dep.contains("::") else dep
			if dep_path.begins_with("uid://"):
				var id: int = ResourceUID.text_to_id(dep_path)
				dep_path = ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
			if dep_path != "" and not seen.has(dep_path):
				stack.append(dep_path)
		# glTF: externe Puffer (.bin) und Bilder stehen in der Datei selbst.
		if path.get_extension() == "gltf":
			_gltf_files(path, stack, seen)
	return seen


func _gltf_files(path: String, stack: Array[String], seen: Dictionary) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	var base: String = path.get_base_dir() + "/"
	for key: String in ["buffers", "images"]:
		for entry: Variant in (data as Dictionary).get(key, []):
			var uri: String = String((entry as Dictionary).get("uri", "")).uri_decode()
			if uri != "" and not uri.begins_with("data:"):
				var p: String = (base + uri).simplify_path()
				if not seen.has(p):
					stack.append(p)


func _collect(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.include_hidden = false
	for f: String in dir.get_files():
		if f.ends_with(".import") or f.ends_with(".uid"):
			continue
		out.append(dir_path + f)
	for d: String in dir.get_directories():
		if d.begins_with("."):
			continue
		_collect(dir_path + d + "/", out)


func _in_any(path: String, prefixes: PackedStringArray) -> bool:
	for p: String in prefixes:
		if path.begins_with(p):
			return true
	return false


func _top_dir(path: String) -> String:
	for p: String in CANDIDATE_DIRS:
		if path.begins_with(p):
			var rest: String = path.trim_prefix(p)
			return p.trim_prefix("res://") + (rest.get_slice("/", 0) + "/" if rest.contains("/") else "")
	return ""


func _size(path: String) -> int:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else 0
