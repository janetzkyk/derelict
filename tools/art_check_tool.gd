@tool
extends EditorScript
## Editor-Werkzeug (AP-02): Skript öffnen, Datei > Ausführen (Strg+Umschalt+X).
## Listet alle Budget-Verstöße des Slice im Ausgabefenster und schreibt docs/ART_CHECK.md.

const REPORT_PATH: String = "res://docs/ART_CHECK.md"


func _run() -> void:
	var result: Dictionary = ArtCheck.run(ArtBudgets.current())
	for v: Variant in result["violations"]:
		push_warning(String(v))
	ArtCheck.write_report(result, REPORT_PATH)
	print("Art-Check: %d Texturen, %d Modelle, %.0f MB, %d Verstöße. Bericht: %s" % [
		int(result["textures"]), int(result["models"]), float(result["texture_mb"]),
		(result["violations"] as Array).size(), REPORT_PATH])
