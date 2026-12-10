class_name LoreArchive
extends RefCounted
## Archiv gelesener Dokumente (P2-09): IDs in user://archive.cfg, bleibt über Tod und
## Neustart erhalten. Test- und Screenshot-Läufe schreiben in eine eigene Datei.

const PATH: String = "user://archive.cfg"
const TEST_PATH: String = "user://archive_test.cfg"
const SECTION: String = "read"
const LIBRARY_PATH: String = "res://resources/lore/lore_library.tres"


static func mark_read(id: StringName) -> void:
	var cfg := ConfigFile.new()
	cfg.load(_path())
	if cfg.has_section_key(SECTION, String(id)):
		return
	cfg.set_value(SECTION, String(id), Time.get_unix_time_from_system())
	cfg.save(_path())


static func is_read(id: StringName) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(_path()) != OK:
		return false
	return cfg.has_section_key(SECTION, String(id))


static func get_read_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	var cfg := ConfigFile.new()
	if cfg.load(_path()) != OK or not cfg.has_section(SECTION):
		return out
	for key: String in cfg.get_section_keys(SECTION):
		out.append(StringName(key))
	return out


## Alle Dokumente des Spiels (für die Archiv-Ansicht im Hauptmenü).
static func get_library() -> Array[LoreDocument]:
	var lib: LoreLibrary = load(LIBRARY_PATH) as LoreLibrary
	return lib.documents if lib != null else ([] as Array[LoreDocument])


## Nur für Tests: Archiv leeren.
static func clear_for_tests() -> void:
	if _path() == TEST_PATH:
		DirAccess.remove_absolute(TEST_PATH)


static func _path() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test") or arg.begins_with("--shot="):
			return TEST_PATH
	return PATH
