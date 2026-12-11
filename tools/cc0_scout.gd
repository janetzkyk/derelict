extends SceneTree
## CC0-Asset-Scout: durchsucht die öffentlichen APIs von Poly Haven und ambientCG
## (beide Quellen sind vollständig CC0) nach Kandidaten für DERELICT und schreibt
## eine Markdown-Liste mit Dreiecks-Budget-Einstufung nach Art Direction 6.1.
## Lädt KEINE Assets herunter, liest nur die Kataloge.
##
## Aufruf (im Projektordner):
##   godot --headless --path . --script res://tools/cc0_scout.gd
##   godot --headless --path . --script res://tools/cc0_scout.gd -- --out=res://docs/ASSET_SCOUT.md --max-tris=20000
##
## Hinweis: Poly Haven verlangt einen eigenen User-Agent (siehe polyhaven.com/our-api).

const USER_AGENT: String = "DerelictCC0Scout/1.0 (Godot)"
const DEFAULT_REPORT_PATH: String = "res://docs/ASSET_SCOUT.md"
const POLYHAVEN_ASSETS_URL: String = "https://api.polyhaven.com/assets?t=models&c=%s"
const POLYHAVEN_PAGE_URL: String = "https://polyhaven.com/a/%s"
const AMBIENTCG_SEARCH_URL: String = "https://ambientcg.com/api/v2/full_json?type=%s&q=%s&limit=%d&include=tagData"
const AMBIENTCG_PAGE_URL: String = "https://ambientcg.com/view?id=%s"
const AMBIENTCG_LIMIT: int = 30
const REQUEST_TIMEOUT_SEC: float = 30.0

# Dreiecks-Budgets aus Art Direction 6.1 (gleiche Werte wie resources/art/budgets.tres)
const TRIS_SMALL_PROP: int = 1500
const TRIS_MEDIUM_PROP: int = 6000
const TRIS_HERO: int = 20000
const DEFAULT_MAX_TRIS: int = 60000

# Poly-Haven-Kategorien, die zum Wrack passen
const POLYHAVEN_CATEGORIES: PackedStringArray = ["industrial", "electronics", "lighting", "shelves", "containers"]
# Tags/Namen, die nicht ins Schiff passen (Outdoor, Holz, Gotik …)
const EXCLUDE_WORDS: PackedStringArray = [
	"wood", "wooden", "gothic", "street", "road", "fence", "car", "tyre", "garden",
	"chandelier", "compost", "hydrant", "manhole", "gutter", "poles", "kitchen", "food",
]
# Wörter, die auf verbotene Farben hindeuten (Art Direction 3.2) – nur Warnung, kein Ausschluss
const COLOR_WARN_WORDS: PackedStringArray = ["green", "cyan", "magenta", "neon", "blue", "colorful", "rainbow"]

# ambientCG-Suchen: Typ -> Suchbegriffe (Materialien nach Art Direction 3.3, Decals für den Atlas)
const AMBIENTCG_QUERIES: Dictionary = {
	"Material": ["diamond plate", "metal walkway", "painted metal", "sheet metal", "rubber", "tiles", "plastic"],
	"Decal": ["leaking", "scratches", "stain", "smear"],
}

var _http: HTTPRequest
var _max_tris: int = DEFAULT_MAX_TRIS
var _report_path: String = DEFAULT_REPORT_PATH
var _word_regex: RegEx = RegEx.create_from_string("[a-z]+")


func _initialize() -> void:
	_parse_args()
	_http = HTTPRequest.new()
	_http.timeout = REQUEST_TIMEOUT_SEC
	root.add_child(_http)
	_run.call_deferred()


func _run() -> void:
	var models: Array[Dictionary] = await _scan_polyhaven()
	var materials: Array[Dictionary] = await _scan_ambientcg()
	var text: String = _build_report(models, materials)
	var file: FileAccess = FileAccess.open(_report_path, FileAccess.WRITE)
	if file == null:
		push_error("CC0-Scout: Kann %s nicht schreiben (%s)" % [_report_path, error_string(FileAccess.get_open_error())])
		quit(1)
		return
	file.store_string(text)
	file.close()
	print("CC0-Scout: %d Modelle, %d Materialien/Decals. Bericht: %s" % [models.size(), materials.size(), _report_path])
	quit(0)


func _parse_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_report_path = arg.trim_prefix("--out=")
		elif arg.begins_with("--max-tris="):
			_max_tris = arg.trim_prefix("--max-tris=").to_int()


func _fetch_json(url: String) -> Variant:
	var headers: PackedStringArray = ["User-Agent: " + USER_AGENT, "Accept: application/json"]
	var err: Error = _http.request(url, headers)
	if err != OK:
		push_warning("CC0-Scout: Anfrage fehlgeschlagen (%s): %s" % [error_string(err), url])
		return null
	var response: Array = await _http.request_completed
	var result: int = response[0]
	var code: int = response[1]
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		push_warning("CC0-Scout: HTTP %d (Ergebnis %d): %s" % [code, result, url])
		return null
	var body: PackedByteArray = response[3]
	return JSON.parse_string(body.get_string_from_utf8())


func _scan_polyhaven() -> Array[Dictionary]:
	var found: Dictionary = {}
	for category: String in POLYHAVEN_CATEGORIES:
		var data: Variant = await _fetch_json(POLYHAVEN_ASSETS_URL % category)
		if not data is Dictionary:
			continue
		for id: String in (data as Dictionary).keys():
			if found.has(id):
				continue
			var info: Dictionary = data[id]
			var tris: int = int(info.get("polycount", 0))
			var words: String = (id + " " + str(info.get("tags", [])) + " " + str(info.get("name", ""))).to_lower()
			if tris <= 0 or tris > _max_tris or _contains_any(words, EXCLUDE_WORDS):
				continue
			found[id] = {
				"id": id,
				"name": str(info.get("name", id)),
				"tris": tris,
				"budget": _budget_class(tris),
				"categories": ", ".join(PackedStringArray(info.get("categories", []))),
				"color_warn": _contains_any(words, COLOR_WARN_WORDS),
				"link": POLYHAVEN_PAGE_URL % id,
			}
	var models: Array[Dictionary] = []
	for entry: Dictionary in found.values():
		models.append(entry)
	models.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tris"]) < int(b["tris"]))
	return models


func _scan_ambientcg() -> Array[Dictionary]:
	var found: Dictionary = {}
	for asset_type: String in AMBIENTCG_QUERIES.keys():
		for query: String in AMBIENTCG_QUERIES[asset_type]:
			var url: String = AMBIENTCG_SEARCH_URL % [asset_type, query.uri_encode(), AMBIENTCG_LIMIT]
			var data: Variant = await _fetch_json(url)
			if not data is Dictionary:
				continue
			for asset: Variant in (data as Dictionary).get("foundAssets", []):
				if not asset is Dictionary:
					continue
				var id: String = str(asset.get("assetId", ""))
				if id.is_empty() or found.has(id):
					continue
				var words: String = (id + " " + str(asset.get("tags", []))).to_lower()
				found[id] = {
					"id": id,
					"name": str(asset.get("displayName", id)),
					"type": asset_type,
					"query": query,
					"color_warn": _contains_any(words, COLOR_WARN_WORDS),
					"link": AMBIENTCG_PAGE_URL % id,
				}
	var materials: Array[Dictionary] = []
	for entry: Dictionary in found.values():
		materials.append(entry)
	materials.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["id"]) < str(b["id"]))
	return materials


func _build_report(models: Array[Dictionary], materials: Array[Dictionary]) -> String:
	var lines: PackedStringArray = []
	lines.append("# CC0-Scout – automatisch erzeugt")
	lines.append("")
	lines.append("Erzeugt am %s mit `tools/cc0_scout.gd`. Quellen: Poly Haven und ambientCG (beide komplett CC0)." % Time.get_datetime_string_from_system(false, true))
	lines.append("Nur Katalogdaten. Bewertung und Empfehlung stehen in `docs/ASSET_ANALYSE.md`. Vor dem Import: Palette (3.1/3.2) und Budget (6.1) prüfen, Zeile in `assets/LICENSES.md`.")
	lines.append("")
	lines.append("## Modelle (Poly Haven, höchstens %d Dreiecke)" % _max_tris)
	lines.append("")
	lines.append("| Asset | Dreiecke | Budget-Klasse | Kategorien | Farbe prüfen |")
	lines.append("| --- | ---: | --- | --- | --- |")
	for m: Dictionary in models:
		lines.append("| [%s](%s) | %d | %s | %s | %s |" % [m["name"], m["link"], m["tris"], m["budget"], m["categories"], "ja" if m["color_warn"] else ""])
	lines.append("")
	lines.append("## Materialien und Decals (ambientCG)")
	lines.append("")
	lines.append("| Asset | Typ | Suchbegriff | Farbe prüfen |")
	lines.append("| --- | --- | --- | --- |")
	for t: Dictionary in materials:
		lines.append("| [%s](%s) | %s | %s | %s |" % [t["name"], t["link"], t["type"], t["query"], "ja" if t["color_warn"] else ""])
	lines.append("")
	return "\n".join(lines)


func _budget_class(tris: int) -> String:
	if tris <= TRIS_SMALL_PROP:
		return "Kleines Prop / Kit-Teil"
	if tris <= TRIS_MEDIUM_PROP:
		return "Mittleres Prop"
	if tris <= TRIS_HERO:
		return "Hero (max. 6) oder dezimieren"
	return "Über Budget – dezimieren"


## Prüft ganze Wörter (nicht Teilstrings), damit z. B. "car" nicht "cardboard" trifft.
func _contains_any(text: String, words: PackedStringArray) -> bool:
	for word_match: RegExMatch in _word_regex.search_all(text):
		if words.has(word_match.get_string()):
			return true
	return false
