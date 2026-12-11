class_name ArtBudgets
extends Resource
## Technical-Art-Budgets nach Art Direction 6.1/6.2 (AP-02). Werden von ArtCheck
## (Kommandozeile `--test=art` bzw. Editor-Werkzeug tools/art_check_tool.gd) geprüft.
## Kategorien ergeben sich aus dem Pfad (Regeln unten) bzw. aus der Größe des Modells.

const PATH: String = "res://resources/art/budgets.tres"

@export_group("Texturen (Kantenlänge in Pixeln)")
@export var trim_sheet_size: int = 2048
@export var tileable_size: int = 1024
@export var decal_atlas_size: int = 2048
@export var hero_size: int = 1024
## Rettungs- und Kryo-Kapsel dürfen 2048 haben.
@export var hero_large_size: int = 2048
@export var prop_size: int = 1024
@export var alien_size: int = 2048
@export var max_trim_sheets: int = 3
@export var max_tileables: int = 6
## Ziel: Texturspeicher des Slice in MB.
@export var texture_memory_mb: float = 1536.0
@export_group("Geometrie (Dreiecke)")
@export var tris_kit_part: int = 1500
@export var tris_small_prop: int = 1500
@export var tris_medium_prop: int = 6000
@export var tris_hero: int = 20000
@export var tris_alien: int = 25000
## Grenze „kleines Prop" (größte Kantenlänge in Metern).
@export var small_prop_extent: float = 1.0
@export_group("Raum")
@export var max_materials_per_room: int = 20
@export_group("Regeln")
## Pfad-Präfix -> Texturkategorie (trim, tileable, decal, hero, hero_large, prop, alien, ignore).
@export var texture_rules: Dictionary = {
	"res://art/trims/": "trim",
	"res://art/decals/": "decal",
	"res://assets/decals/": "decal",
	"res://assets/models/lauscher/": "alien",
	"res://assets/fonts/": "ignore",
	"res://resources/ui/": "ignore",
	"res://assets/ui/": "ignore",
	"res://assets/Vefects/": "decal",
	# Biotech-Kit: drei Trim-Sheets (je Albedo/Normal/ORM), Decal-Blatt, Polsterwand als Kachel.
	"res://assets/models/biotech/textures/T_Trim_": "trim",
	"res://assets/models/biotech/textures/T_Decals": "decal",
	"res://assets/models/biotech/textures/T_PaddedWall": "tileable",
	"res://assets/models/items/textures/T_Trim_": "trim",
	# CC0-Materialien (ambientCG/Poly Haven), kachelbar, 1K.
	"res://assets/materials/": "tileable",
}
## Pfad-Präfix -> Meshkategorie (kit, small_prop, medium_prop, hero, alien). Ohne Regel
## entscheidet die Modellgröße (klein / mittel).
@export var mesh_rules: Dictionary = {
	"res://assets/models/lauscher/": "alien",
	"res://scenes/props/cryo_pod": "hero",
	"res://scenes/escape/escape_pod": "hero",
	# CC0 Poly Haven (2026-12-11): Verteilerpult-Instrument und CRT-Terminal sind Hero-Assets.
	"res://assets/models/polyhaven/vintage_spacecraft_instrument/": "hero",
	"res://assets/models/polyhaven/television_01/": "hero",
}
## Hero-Assets mit 2048er Texturen (Kapseln).
@export var hero_large_prefixes: PackedStringArray = PackedStringArray([
	"res://scenes/props/cryo_pod", "res://scenes/escape/escape_pod",
])


static func current() -> ArtBudgets:
	return load(PATH) as ArtBudgets


func texture_category(path: String) -> String:
	return _match(texture_rules, path, "prop")


func mesh_category(path: String) -> String:
	return _match(mesh_rules, path, "")


func texture_limit(category: String) -> int:
	match category:
		"trim":
			return trim_sheet_size
		"tileable":
			return tileable_size
		"decal":
			return decal_atlas_size
		"hero":
			return hero_size
		"hero_large":
			return hero_large_size
		"alien":
			return alien_size
	return prop_size


func triangle_limit(category: String) -> int:
	match category:
		"kit":
			return tris_kit_part
		"small_prop":
			return tris_small_prop
		"hero":
			return tris_hero
		"alien":
			return tris_alien
	return tris_medium_prop


func _match(rules: Dictionary, path: String, fallback: String) -> String:
	var best: String = ""
	for prefix: Variant in rules:
		var p: String = String(prefix)
		if path.begins_with(p) and p.length() > best.length():
			best = p
	return String(rules[best]) if best != "" else fallback
