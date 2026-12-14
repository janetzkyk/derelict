extends SceneTree
## Betroffenheitsanalyse: welche Tests braucht eine Änderung? Liest geänderte Dateien
## (Standard: `git diff --name-only HEAD` + neue, nicht ignorierte Dateien), ordnet sie über
## TestCatalog.FILE_RULES Systemen zu, nimmt die direkt abhängigen Systeme dazu und schlägt
## je Suite einen Aufruf vor. Führt selbst nichts aus (das macht tools/run_tests.ps1 -Run).
##
## Aufruf:
##   godot --headless --path . --script res://tools/test_impact.gd -- [--files=a.gd,b.tscn] [--depth=1|2]
##   --files   nur diese Dateien (Pfade relativ zum Projekt); sonst git diff + neue Dateien
##   --depth   1 = System + direkt abhängige (Standard), 2 = eine Ecke weiter
## Ausgabe: Bericht, danach je Suite eine Zeile "RUN: <argumente>".

const DEFAULT_DEPTH: int = 1
## Ab diesem Anteil der Tests einer Suite lohnt die Auswahl nicht mehr: volle Suite.
const FULL_SUITE_SHARE: float = 0.75


func _init() -> void:
	var files: Array[String] = []
	var depth: int = DEFAULT_DEPTH
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--matrix":
			_print_matrix()
			quit()
			return
		if arg.begins_with("--select="):
			_print_selection(arg.get_slice("=", 1))
			quit()
			return
		if arg.begins_with("--files="):
			for f: String in arg.get_slice("=", 1).split(",", false):
				files.append(f.strip_edges())
		elif arg.begins_with("--depth="):
			depth = clampi(int(arg.get_slice("=", 1)), 0, 3)
	if files.is_empty():
		files = _git_changed_files()
	_report(files, depth)
	quit()


func _report(files: Array[String], depth: int) -> void:
	var direct: Array[String] = []
	var forced_suites: Array[String] = []
	var unknown: Array[String] = []
	var ignored: int = 0
	print("== Betroffenheitsanalyse (%d Datei(en)) ==" % files.size())
	for f: String in files:
		var rule: Variant = TestCatalog.systems_for_file(f)
		if rule == null:
			unknown.append(f)
			continue
		var list: Array = rule as Array
		if list.is_empty():
			ignored += 1
			continue
		print("  %s -> %s" % [f, ", ".join(PackedStringArray(list))])
		for entry: Variant in list:
			var s: String = String(entry)
			if s.begins_with("suite:"):
				if not forced_suites.has(s.substr(6)):
					forced_suites.append(s.substr(6))
			elif not direct.has(s):
				direct.append(s)
	if ignored > 0:
		print("  (%d Datei(en) ohne Testbedarf: Doku, Werkzeuge, Screenshots, Runner-Hilfen)" % ignored)
	for f: String in unknown:
		print("  ? %s -> keine Regel: von Hand einordnen und in TestCatalog.FILE_RULES ergänzen" % f)

	var critical: Array[String] = []
	for s: String in direct:
		if TestCatalog.CRITICAL.has(s):
			critical.append(s)
	var affected: Array[String] = direct.duplicate()
	for i: int in depth:
		affected = TestCatalog.affected_systems(affected)
	print("\nGeändert (direkt): %s" % (", ".join(PackedStringArray(direct)) if not direct.is_empty() else "-"))
	print("Über Ecken betroffen: %s" % _without(affected, direct))

	var run: Dictionary = {}   # suite -> Argumente
	if not critical.is_empty():
		print("\nKritisches System geändert (%s): volle Suiten p1, p2, restart." % ", ".join(PackedStringArray(critical)))
		for suite: String in ["p1", "p2", "restart"]:
			run[suite] = TestCatalog.SUITE_FULL_ARG[suite]
	for suite: String in forced_suites:
		run[suite] = TestCatalog.SUITE_FULL_ARG[suite]
	var unit_ids: Array[String] = TestCatalog.tests_for_systems(direct)
	var all_ids: Array[String] = TestCatalog.tests_for_systems(affected)
	for suite: String in TestCatalog.suites_of(all_ids):
		if run.has(suite):
			continue
		var in_suite: int = 0
		var total: int = 0
		for id: String in TestCatalog.TESTS:
			if TestCatalog.TESTS[id]["suite"] == suite:
				total += 1
				if all_ids.has(id):
					in_suite += 1
		if TestCatalog.WHOLE_SUITES.has(suite) or float(in_suite) / total >= FULL_SUITE_SHARE:
			run[suite] = TestCatalog.SUITE_FULL_ARG[suite]
		else:
			run[suite] = "--test=impact:%s --suite=%s" % [",".join(PackedStringArray(direct)), suite] if depth == 1 \
				else "--test=%s --suite=%s" % [",".join(PackedStringArray(_ids_in(all_ids, suite))), suite]
	print("\nUnit-Tests (direkt): %s" % (", ".join(PackedStringArray(unit_ids)) if not unit_ids.is_empty() else "-"))
	print("Tests der betroffenen Systeme: %s" % _without(all_ids, unit_ids))
	if not unknown.is_empty():
		print("\nAchtung: %d Datei(en) ohne Regel. Im Zweifel die volle Suite der Phase laufen lassen." % unknown.size())
	if run.is_empty():
		print("\nKein Testlauf nötig.")
	else:
		print("\nVorschlag (je Suite ein Prozess):")
		for suite: String in TestCatalog.SUITE_ORDER:
			if run.has(suite):
				print("RUN: %s" % run[suite])


## --matrix: Betroffenheitsmatrix als Markdown-Tabelle (für docs/TESTPLAN.md).
func _print_matrix() -> void:
	print("| System | Inhalt | Direkt abhängig (über Ecken) | Unit-Tests | Zusätzlich bei impact |")
	print("|---|---|---|---|---|")
	for s: String in TestCatalog.SYSTEMS:
		var deps: Array = TestCatalog.DEPENDENTS.get(s, [])
		var unit: Array[String] = TestCatalog.tests_for_systems([s])
		var extra: String = _without(TestCatalog.tests_for_systems(TestCatalog.affected_systems([s])), unit)
		var dep_text: String = ", ".join(PackedStringArray(deps)) if not deps.is_empty() else "-"
		if TestCatalog.CRITICAL.has(s):
			dep_text = "**kritisch: volle Suiten p1, p2, restart**"
			extra = "-"
		print("| `%s` | %s | %s | %s | %s |" % [s, TestCatalog.SYSTEMS[s], dep_text,
			", ".join(PackedStringArray(unit)) if not unit.is_empty() else "-", extra])


## --select=<auswahl>: nur die Aufrufe je Suite mit Treffern ausgeben.
func _print_selection(selector: String) -> void:
	var unknown: Array[String] = []
	var ids: Array[String] = TestCatalog.resolve(selector, unknown)
	if not unknown.is_empty():
		print("Unbekannt: %s (Systeme: %s)" % [", ".join(PackedStringArray(unknown)), ", ".join(PackedStringArray(TestCatalog.SYSTEMS.keys()))])
	print("Auswahl %s: %s" % [selector, ", ".join(PackedStringArray(ids)) if not ids.is_empty() else "keine Tests"])
	for suite: String in TestCatalog.suites_of(ids):
		print("RUN: %s" % TestCatalog.command_for(suite, selector))


func _ids_in(ids: Array[String], suite: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in ids:
		if TestCatalog.TESTS[id]["suite"] == suite:
			out.append(id)
	return out


func _without(list: Array[String], minus: Array[String]) -> String:
	var out: PackedStringArray = PackedStringArray()
	for x: String in list:
		if not minus.has(x):
			out.append(x)
	return ", ".join(out) if not out.is_empty() else "-"


## Geänderte und neue Dateien laut git (relativ zum Projekt).
func _git_changed_files() -> Array[String]:
	var files: Array[String] = []
	var root: String = ProjectSettings.globalize_path("res://")
	for args: Array in [["diff", "--name-only", "HEAD"], ["ls-files", "--others", "--exclude-standard"]]:
		var out: Array = []
		var full: PackedStringArray = PackedStringArray(["-C", root])
		full.append_array(PackedStringArray(args))
		if OS.execute("git", full, out, true) != 0:
			push_warning("git %s fehlgeschlagen" % " ".join(PackedStringArray(args)))
			continue
		for line: String in String(out[0]).split("\n", false):
			var f: String = line.strip_edges()
			if not f.is_empty() and not files.has(f):
				files.append(f)
	return files
