# DERELICT – Projekt-Logbuch für alle Threads

**Regel:** Jeder Thread liest diese Datei vor Arbeitsbeginn und trägt nach Abschluss kurz ein, was passiert ist.
Neueste Einträge oben, pro Eintrag höchstens ca. 15 Zeilen. Details gehören in `README.md` bzw. `docs/`.

Vorlage:

```
## JJJJ-MM-TT – Thema (Thread)
- Geändert: …
- Entscheidungen/Annahmen: …
- Offen: …
- Tests: …
```

---

## 2026-12-11 – Demo-Fassung: Level-Optik, echte Sounds, Spielerfigur (Thread „Level-Überarbeitung")
- Level: neuer Demo-Ausbau `SliceDressing` (Daten `resources/levels/slice_dressing.tres`, Klasse `LevelDressing`): 106 MegaKit-Wandmodule (Medbay/Deck A = WallAstra geteilt, Engineering/Deck B/Kapseldeck = WallAstra, Korridore = WallBand) verkleiden jede Raumwand, auf Wandlänge/-höhe gestreckt, vom Cutaway geschnitten (`palette_surface_cut.gdshader`, gemeinsamer Code in `palette_surface.gdshaderinc`). Dazu 25 Möbel an freien Wandstücken (Kollision Welt-Ebene, vor dem Navmesh-Bake) und 21 Bodenteile ohne Kollision; Türen, Spinde, Maschinen, Spawnpunkte bleiben frei (Seed-RNG, Salz 4241).
- Sounds: 39 Klänge aus 8 CC0-Paketen von OpenGameArt, aufbereitet mit dem neuen Offline-Werkzeug `tools/audio_render.gd` (Movie-Maker-Mischung, Schnitt, Pitch, Schichten, Normalisierung). `Sfx` ist jetzt eine Klangbank mit Randomizer-Varianten, synthetisch nur noch Alarm, Brummen, Triebwerk (und Rückfall, falls Dateien fehlen).
- Neue Klang-Hooks: weiche Schritte beim Schleichen, Lampenklick, Wurf-Luftzug, Spind zu, Keuchen bei wenig Ausdauer (`ProximityAudio`, unabhängig von `enabled`), Lauscher-Jagdschrei und Knurren bei Untersuchen/Suchen (60 %, eigener `VoiceAudio`, gedämpft hinter Wänden), Jumpscare-Schreie aus Aufnahmen.
- Spielerfigur: Overall-Material (Rubber004-Relief), Ausrüstungskoffer am Rücken (SciFi Essentials), Wurf-Animation (UAL1 `Spell_Simple_Shoot`).
- Entscheidung Lauscher: Spinnen-Rig bleibt. Geprüft: Quaternius Ultimate Monsters/Animated Alien (niedlich), MegaKit-Aliens (Augen, nur Idle), OGA „Alien Bug" (Cartoon mit Augen). Kein CC0-Modell ohne Augen mit Animationen gefunden; ein Humanoid aus dem Spieler-Basismodell wäre von oben kaum vom Spieler zu unterscheiden. Das Rig entspricht Art Direction 4.1 (augenlos, Chitin, Membranen, Mandibeln) und hat zustandsabhängige IK-Animation.
- Tests: `--test=p2` 71/71 (6 neue DEMO-Prüfungen), `--test=all` 49/49, `--test=restart` ok, `--test=menu` 2/2, `--test=art` 18/18. Export-Filter neu erzeugt, Windows-EXE 274 MB.
- Offen: Anzug bleibt ein umgefärbter Körper (kein CC0-Raumanzug mit UE-Skelett gefunden); Lautstärken nur nach Messwerten gesetzt, im Spiel probehören; Linux-Build nicht neu exportiert; Funknachricht (Intro) fehlt noch.


## 2026-12-11 – EXE verkleinert: ungenutzte Kit-Dateien vom Export ausgeschlossen (Thread „CC0-Assets")
- Neu: `tools/export_usage.gd` sammelt die Abhängigkeiten aller Spiel-Szenen/-Resources/-Skripte (inkl. Graubox, Menüs, Credits, Items, PropDefinitions, Pfad-Strings in Skripten und glTF-Puffern/-Bildern) und schreibt `tools/export_exclude.txt` + `docs/EXPORT_USAGE.md`.
- `export_presets.cfg` (Windows + Linux): 529 ungenutzte Dateien aus Sci-Fi Starter Kit (v. a. 74 Texturen, 171 MB), Vefects (Demo), `assets/models/` (ungenutzte Quaternius-Kopien) und `assets/materials/` (Originale vor dem Paletten-Umbau) ausgeschlossen. Dateien bleiben im Projekt.
- Ergebnis: Windows-EXE 623 → 271 MB (12 Teile), Linux 588 → 235 MB (11 Teile), `*_ZUSAMMENSETZEN.bat` angepasst.
- Achtung: Wer ein neues Kit-Teil benutzt, muss das Skript neu laufen lassen und den Filter aktualisieren (README, Abschnitt Windows-Export).
- Tests mit der exportierten EXE: `--test=all` 49/49, `--test=p2` 65/65 (inkl. Credits), `--test=restart` ok; Screenshots Engineering und Kapseldeck aus der EXE ohne Fehler.

## 2026-12-11 – Wand-Shader mit CC0-Texturen + neuer Build (Thread „CC0-Assets")
- Geändert: `ship_surface.gdshader` hat je Zone (Paneel, Rahmen, Sockel) optionale Albedo-/Normal-/Rauheits-Texturen (`use_panel_tex`, `use_frame_tex`, `use_base_tex`). Projektion über das Paneelraster (Wandebene, Krone in XZ), 4 m pro 1K-Kachel = 256 px/m, Paneele mit zufälligem Ausschnitt. Textur moduliert nur die Helligkeit der Zonenfarbe (Palettenton bleibt, Albedo 0,102–0,784). Ohne Textur, Cutaway, Schnittdeckel und Schattenkopien: unverändert.
- Grafikstufe: neuer Shader-Global `surface_normal_maps` (QualityPreset `surface_normal_maps`, auf Niedrig/Steam Deck aus), gilt auch für die Böden.
- Materialien: Lack (PaintedMetal004) auf Rahmen aller Wände + `machine_panels`, Schotten (`door_bulkhead`), Spinde (`locker_paint`), Rahmen/Lampenkörper (`frame_anthracite`); Gummi (Rubber004) auf allen Fußleisten; Blaugrau-Paneel (blue_metal_plate) auf den Kapseldeck-Wänden.
- Materialanzahl gesenkt: PaletteRemap teilt jetzt Materialien mit gleichen Parametern (gleiches Trim-Sheet aus mehreren glTF), Verteilerpult und Kapsel-Konsole nutzen `machine_panels`, ersetzte Platzhalter-Meshes werden entfernt. Engineering 38 → 25, Kapseldeck 30 → 22, Büro 22 → 18 (Budget 20; Rest sind v. a. Lampen-/Leuchtmaterialien).
- Build: `export_presets.cfg` schließt die Quaternius-Rohpakete aus (wurden heute erstmals importiert und hätten die EXE auf 906 MB gebracht). Windows `build/DERELICT/DERELICT.exe` 623 MB (28 Teile + `EXE_ZUSAMMENSETZEN.bat`), Linux 588 MB (26 Teile). Die exportierte EXE besteht `--test=p2` inkl. Credits-Tests.
- Offen: EXE deutlich größer als vorher (289 MB): Sci-Fi Starter Kit wird komplett exportiert (ca. 290 MB importiert, davon viele 2048er-Texturen ungenutzt) → Kit ausdünnen oder Exportfilter. Texturspeicher Slice 152 → 164 MB.
- Tests: `--test=all` 49/49, `--test=p2` 65/65, `--test=restart` ok, `--test=art` 18/18 (5 bekannte Verstöße), `--test=menu` 2/2.

## 2026-12-11 – CC0-Assets für den Art-Stil + Reiter „Lizenzen & Credits" (Thread „CC0-Assets")
- Geladen (nur Art-Stil, alles CC0, 1K, ~44 MB): 11 Poly-Haven-Modelle (`assets/models/polyhaven/`, glTF, nicht zu .glb zusammengefasst), 5 ambientCG-Materialien + Poly-Haven-Textur blue_metal_plate (`assets/materials/`), 3 Leaking-Decals (`assets/decals/ambientcg/`). Nichts fehlgeschlagen.
- Aufbereitung: `tools/cc0_prepare.gd` zieht Albedos entsättigt auf Palette 3.1 (`*_palette_albedo.*`), rechnet Leaking-Masken in Alpha-Decals um, listet Dreiecke. Texturen VRAM + Mipmaps (Normal-Maps als Normal Map). 6 Materialien als `resources/art/materials/cc0_*.tres`, 11 PropDefinitions `resources/art/props/ph_*.tres` (palette_remap).
- Eingebaut (nur Optik): Böden Engineering = Riffelblech, Schacht = Gitterrost, Medbay = Fliese (neue `use_maps`-Option in `ship_floor.gdshader`); Sicherungskasten = Utility Box 01; Verteilerpult = Television 01 (CRT-Shader-Bildschirm) + Vintage Spacecraft Instrument (neues `scenes/props/prop_visual.gd`); 1 Regal im Lager B = Steel Frame Shelves; Boden-Decals Leaking statt placeholder_stain/oil.
- Nur abgelegt: Television 02, Utility Box 02 (6.268 Dreiecke) und Worn Metal Rack (6.372) über Budget; Fire Alarm (2.705), Cassette Player (4.830), Oil Tin (2.834), Propane Tank (5.238) über Kleinprop-Budget 1.500 → erst dezimieren; PaintedMetal004, Rubber004, blue_metal_plate (Wand-Shader hat noch keine Texturen).
- Neu: Reiter „Lizenzen & Credits" (`scenes/ui/credits/`) in Haupt- und Pausenmenü, Daten aus `resources/credits/asset_credits.json` (30 Einträge, im Export per include_filter). LICENSES.md: Hinweis oben + neue Zeilen. Screenshot-Option `--ui=focus:<Knoten>` (braucht `--map=slice`).
- Entscheidungen: Hero-Plätze für Instrument und Television 01 (`budgets` mesh_rules), `assets/materials/` = Kategorie tileable. Pod-Konsole unverändert.
- Offen: Engineering jetzt 36 Materialien (Budget 20, vorher 32); Utility Box trägt noch „DANGER"-Aufkleber (entsättigt); Texturspeicher 117 → 152 MB.
- Tests: `--test=all` 49/49, `--test=p2` 65/65 (5 neue Credits-Tests), `--test=restart` ok, `--test=art` 18/18 (keine neuen Verstöße), `--test=menu` 2/2.

## 2026-12-11 – Post-FX deutlich sichtbar gemacht (Thread „Art-Pass")
- Ursache: Werte waren nach Art Direction sehr klein (Grain 3 % nur auf hellen Pixeln, Vignette 0.3 auf ohnehin dunklen Ecken, Aberration nur bei Herzschlag-Puls, also im normalen Spiel 0). Die Regler kamen an, bewirkten aber kaum sichtbare Änderung.
- Geändert: `scenes/fx/post_fx.gd` + `assets/shaders/post_fx.gdshader`: Grain 7 % mit Grundanteil auch im Dunkeln, Vignette 0.55 ab 30 % Radius, Aberration 1.5 px immer + 3 px bei Puls 1 (linear zum Rand). Regler gehen jetzt bis 200 % (`GameSettings.MAX_EFFECT_STRENGTH`).
- Entscheidung: Nutzerwunsch „sichtbar" geht vor der Art-Direction-Obergrenze (2–4 % Grain, 2–3 px). Bei 0 bleibt alles aus.
- Neu: Screenshot-Option `--fx=0..2` (setzt alle drei Regler, ohne zu speichern).
- Tests: siehe README, Art-Test angepasst (Aberration in Ruhe > 0, mit Puls größer).

## 2026-12-11 – Art-Pass AP-01 bis AP-10 (Thread „Art-Pass")
- Geändert: Palette als Resource (`resources/art/palette.tres`, Shader-Globals), Amber statt Türkis überall, Biotechnica-Theme der Slice (`resources/art/biotechnica_theme.tres`) mit Sektionscodes, Status-Lampen, Notlicht nur ohne Strom.
- Taschenlampe 32° Kegel (FlashlightStyle), Sichtzonen A/B/C (Zone C 12 % hell, entsättigt), Cutaway mit Schattenkopien, Post-FX (Grain/Aberration/Vignette), Interaktions-Umriss (Standard aus), Lauscher mit Chitin/Membranen/Mandibeln.
- Quality-Presets Low/Medium/High neu (Steam Deck → automatisch Low), Art-Check-Tool (`tools/art_check_tool.gd` → `docs/ART_CHECK.md`), Import-Regeln (`assets/IMPORT_RULES.md`), Texturen VRAM-komprimiert (473 → 117 MB).
- Annahmen: Graubox (Phase 1) behält altes Theme; 8-Bein-Spinne bleibt (6-Bein-Modell = ASSET); Weltbeschriftungen Englisch.
- Offen: 5 Modelle über Dreiecksbudget, Engineering 32 statt 20 Materialien, Trim-/Decal-Atlas fehlt, Mandibeln im Jumpscare kaum sichtbar, Steam-Deck-FPS-Messung und 3-Personen-Gate (`docs/ART_GATE.md`) nur beim Nutzer möglich.
- Tests: `--test=all` 49/49, `--test=p2` 60/60, `--test=restart` ok, `--test=art` 18/18.

## 2026-12-10 – Neue Assets, Spielermodell, Items, HUD, Release, GitHub (Thread „Phase 2 Vertical Slice umsetzen")
- Map: Deko aus MegaKit/SciFi Essentials über LevelTheme (`wall_props`, `wall_accents`, `corner_props`), eigene Kollisionsebene `DECOR_LAYER` (Bit 6), Spieler/Alien `collision_mask = 41`. Wände/Böden: saubere Laborplatten, Bio-Befall nur stellenweise (`infest_threshold` in den Shadern).
- Spieler: `Superhero_Male` mit UAL-Animationen statt Kapsel (gleiches Skelett, kein Retargeting).
- Items: Modelle aus SciFi Essentials (`assets/models/items/`, eigener Texturordner wegen gleichnamiger MegaKit-Texturen), Hervorhebung per Randschein-Shader, Licht, Schweben/Drehen.
- HUD neu mit globalem Theme (`resources/ui/derelict_theme.tres`, in `project.godot` unter `[gui]`), Ziel-Panel, Akku-Warnung.
- Taschenlampe stärker (Energie 12, Reichweite 20). Sichtweite ohne Lampe auf Nutzerwunsch NICHT reduziert.
- Release Discord: Menü „Phase 2 · Spielbare Vorabversion“, Fragebogen aus (`questionnaire.enabled = false`, Log läuft weiter), Helligkeit wirkt erst nach Schließen des Pausenmenüs, Spind-Hinweis ohne „Atem anhalten“. Discord-Text: `/mnt/project-files/derelict/discord/phase2_post.md`.
- `*_ZUSAMMENSETZEN.bat` nehmen jetzt beliebig viele Teile und prüfen die Größe (nach jedem Export Sollgröße anpassen).
- GitHub: privates Repo `janetzkyk/derelict`, Branch `main` = Release-Stand vom 2026-12-10 (spätere Art-Pass-Änderungen noch nicht gepusht). Sci-Fi Starter Kit, Vefects, Quaternius-Rohpakete und `sounds/` per `.gitignore` ausgeschlossen. Lokales Repo entsteht durch einmaliges `GIT_EINRICHTEN.bat` (löscht sich danach selbst).
- Offen: P1-05 (Navigation, Graubox) schlägt gelegentlich zeitbedingt fehl, bei Wiederholung grün.
- Tests: p2 60/60, all 49/49, restart ok, menu 2/2.

## bis 2026-12-10 – Phase 2 Vertical Slice (Thread „Phase 2 Vertical Slice umsetzen")
- P2-01 bis P2-18 umgesetzt: Slice-Karte (Medbay → Korridor A → Engineering → Korridor B → Kapseldeck + Schacht), Strom (`PowerGrid`), Items, 8 Lore-Dokumente, Fluchtkapsel, Director, Audio-Busse, Koop-Vorbereitung (`docs/KOOP_RPC_BERICHT.md`), Menüs, Playtest-Log + Fragebogen, Lauscher als Spinne mit Bein-IK, Jumpscare.
- Graubox-Karte bleibt für Tests (`-- --map=graybox`).
- Builds: `build/DERELICT` (Windows) und `build/DERELICT_Linux`, jeweils in Teilen + `*_ZUSAMMENSETZEN.bat`.
- Offen: LightmapGI (Wände entstehen zur Laufzeit), Platzhalter-Decals und -Schrei.

## Phase 1 – Graubox (abgeschlossen)
- P1-01 bis P1-10: Schleichen/Gehen/Sprinten, Taschenlampe mit Sichtkegel, Wand-Cutaway, StimulusBus, Alien-State-Machine, Inventar, 10 Spinde, Tod/Neustart mit Seed, Hauptmenü, DE/EN. Nicht mehr verändern.
