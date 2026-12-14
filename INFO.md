# DERELICT – Projekt-Logbuch für alle Threads

**Regel:** Jeder Thread liest diese Datei vor Arbeitsbeginn und trägt nach Abschluss kurz ein, was passiert ist.
Neueste Einträge oben, pro Eintrag höchstens ca. 15 Zeilen. Details gehören in `README.md` bzw. `docs/`.

**Test-Regel (Details: `docs/TESTPLAN.md`):** Erst Betroffenheitsanalyse (`.\tools\run_tests.ps1 -Files <eigene Dateien>`), dann Unit-Test des geänderten Systems (`--test=unit:<system>`), zum Abschluss die betroffenen Systeme (`.\tools\run_tests.ps1 -Files <eigene Dateien> -Run`). Voller Lauf (`-Full`) nur vor EXE-Export/Release, bei kritischen Dateien (`main.gd`, `run_state.gd`, `project.godot`, `graybox_level.gd`) oder unklarer Zuordnung. Neue Tests laufen auch einzeln und kommen in `TestCatalog`. Unter „Tests“ die Stufe nennen.

Vorlage:

```
## JJJJ-MM-TT – Thema (Thread)
- Geändert: …
- Entscheidungen/Annahmen: …
- Offen: …
- Tests: …
```

---

## 2026-12-14 – Stand committet und gepusht (Thread „Git-Push")
- Alle offenen Änderungen (Phase 3a + Fixes) committet und nach `main` gepusht. Die Vermerke „Nichts committet" weiter unten sind damit überholt.
- Entscheidung Spieleautor: es gibt nur noch den Branch `main`; die `claude/*`-Branches (vollständig in `main` enthalten) sind lokal und auf GitHub gelöscht.
- `build/`, Rohpakete und lizenzierte Kits bleiben per `.gitignore` draußen. Das GitHub-Repo ist öffentlich.
- Tests: keine neu ausgeführt (reiner Git-Vorgang).

## 2026-12-14 – Schiff als Spielstart + Deck-Fehler behoben, neue EXE (Thread „Phase 3a")
- Spielstart: ohne `--map`/`--test`/`--shot`/`--bench` lädt Main das generierte Schiff (`Main.DEFAULT_MAP_IS_SHIP`, `is_default_ship_start()`); Slice per `--map=slice`. Tests ohne `--map` bleiben auf ihren Karten.
- Wand-Cutaway (`ship_surface`, `palette_surface(.gdshaderinc)`, `wall_cutaway`, `vegetation`): Schnitthöhen relativ zur Spielerhöhe statt Welt-y. Vorher auf Deck 1 alle Wände weg, auf Deck 3 nie geschnitten.
- Zielen: Maus-Zielebene in `player.gd` auf `global_position.y` statt y = 0 (Blickführung auf anderen Decks).
- Kit: Außenecken-Säule (Column_Astra, asymmetrisch) ragte je nach Wandende bis 0,84 m schräg in Türöffnungen; jetzt zur Öffnung ausgerichtet und um `OUTER_CORNER_SETBACK` 0,37 zurückgesetzt (`kit_builder.gd`, betrifft auch Slice).
- Sicht: Objekte auf einem anderen Deck sind nie sichtbar (`vision_cone.gd`); der Lauscher vom Nachbardeck wirkte vorher wie „in der Wand festgesteckt". Langlauf 12 Seeds × 5 Min: längster Stillstand 5,3 s, kein echtes Festhängen; Wand-Kollision je Deck per Strahlen geprüft, keine Lücken.
- Tests: Voll grün (all 49, p2 90, art 28, restart, menu 2), p3a 83, ship 25 (Seeds 1/7/42), Kapsel-Bot. EXE neu (287 MB), alte als `DERELICT_2026-12-14_1817.exe`; EXE: all, p2, ship, Bot grün.
- Offen: hohe Wandsäulen an Bildschirmrändern kippen durch die Perspektive optisch nach außen (kein Modellfehler). Wandpaneel-Muster (`ship_surface`) nutzt weiter Welt-y, auf Deck 1/3 leicht versetzt. `--profile-load` meldet Parse-Fehler beim Laden (auch auf der Slice, vorbestehend). Nichts committet.

## 2026-12-14 – Windows-EXE mit Stand Phase 3a (Thread „Phase 3a")
- `build/DERELICT/DERELICT.exe` (287 MB) neu, vorherige gesichert als `DERELICT_2026-12-14_0747.exe`.
- Exportfilter: `tools/export_usage.gd` schließt jetzt 534 Kit-Dateien aus (vorher 567). 34 Kit-Dateien werden von den neuen Modulen gebraucht und waren im alten Filter noch ausgeschlossen. Filter in allen drei Presets = generische Muster (`tools/*`, Rohpakete) + `tools/export_exclude.txt`.
- EXE-Tests: all 49/49, p2 90/90, ship 25/25 (Seed 42), Kapsel-Bot (Seed 40) grün, Schiff rendert im Fenster.
- Hinweis: „Neuer Run" im Menü startet weiter die Slice-Karte; das generierte Schiff nur mit `DERELICT.exe -- --map=ship`. Nichts committet.

## 2026-12-14 – Phase 3a „Das Schiff" umgesetzt, Gate 3a automatisch grün (Thread „Phase 3a")
- Pakete in der vom Spieleautor bestätigten Reihenfolge P3-02 → 03 → 01 → 05 → 04 → 06 → 07 → 08 → 09 → 10 → 11 → 12, Start trotz offenem P2-Gate (Entscheidung „1ja, 2ja, 3ja").
- **Vorschlag-Werte als @export-Startwerte übernommen:** Deckabstand 4 m, `deck_damping` 0,35, Treppen-/Aufzugschacht 0,7, 2 Treppenhäuser je Deckpaar, ≥ 2 Rundwege je Deck, Ladezeit < 10 s, 3–5 Sektionen stromlos per Seed, Life-Support-Abklingzeit 120 s, Atemreiz im Anzug ×2, Option „Werte als Zahl“, Versteck-Sinne (Spind Gehör+Sicht, Kryo +Geruch, Bett nur Sicht, Kiste alles, laut), Ziel-Panel auch auf der Slice-Karte aus (`HUD.show_objective` = false), Teleport-Bot für die Kapsel. P3-11: Magnetstiefel ×0,6, Rumpf-Lärmfaktor 0,25, Tiefpass 500 Hz/−6 dB, Vakuum 25/s.
- **Gangnetz Variante B** (Entscheidung „B"): Gänge aus Einzelmodulen `scenes/levels/modules/connectors/corridor_*` (Ecke, T, Kreuzung, gerade 5/10 mit Tür-Slots), Türen nur auf Slots (5-Zellen-Raster), Schiffslänge Vielfaches von 5. Kreuzung gebaut, im Leiter-Grundriss noch ungenutzt.
- **Sektions-Varianten:** 33 Module (je 3 für 11 Sektionen) per `tools/module_variants.tscn` aus Textkarten gebaut. Spezialobjekte (Selbstzerstörung, Notsignal, Proben, Brennstäbe …) sind `SetPiece`-Platzhalter mit CC0-Kit-Modellen (# ASSET). Vegetation prozedural (`VegetationPatch`, Sichtblocker auf Ebene 7 „SightBlocker"), EVA als `EvaZone`.
- **P3-12:** `ShipMapTerminal` (Brücke + je Deck im Gang) öffnet `ShipMapPanel` (besuchte Räume hell, Sektionsnamen, Statusmeldungen, Deckwechsel ui_left/right, pausiert nicht). Kein Questlog: Kapsel/Konsole zeigen Status-Lampe (Bernstein/Rot) und Anlagen-Bildschirm. `resources/escapes/escape_pod_full.tres` mit `survive_section`.
- **Tests (Gate 3a, voll):** `-Full` grün (all 49/49, p2 90/90, art 28/28, restart, menu 2/2), p3a 83/83 auf 1.000 Seeds (0 ungültig, 0 Wiederholungen), ship 25/25 auf 12 Seeds (Ladezeit ~1,8 s), Kapsel-Bot 20/20 Seeds. Kein Export, nichts committet.
- **Befund fürs Gate:** Dreiecks-Budget 250.000 je Raum wird in einigen Varianten-Räumen überschritten (Brücke bis 289.000, Hydroponik 279.000; auch die alte Engineering A 270.000). Draw Calls ok (≤ 784 von 1.000).
- Offen (manuell): Gate-Playtest (3 Tester, 20–45 Min.), Orientierung im Fragebogen ≥ 3,5, Steam-Deck ≥ 40 FPS je Sektion; Frage zu Wartungsschächten in Keycard-Sektionen (bis Antwort: zählen als gültiger Weg); Tri-Budget; echte Modelle für Set-Pieces und Pflanzen; EVA-Außenbereich ist noch ein Innenraum ohne Rumpf-Optik.
## 2026-12-14 – Spielerfigur geht statt zu joggen, kein Fußschleifen mehr (Thread „Spielerfigur Gehen/Fuß")
- Ursachen Fuß (gemessen an Fußbahnen je Clip, Skript im Scratchpad): Ruhepose des Quaternius-Anzugs ist ein Ausfallschritt: Becken verdreht (rechtes Hüftgelenk 11 cm vor dem linken, blieb nach dem letzten Fix in jeder Pose), linker Fuß ~65° nach außen gedreht (`SILHOUETTE_KEEP` behielt das), Fußgelenk an der Ferse auf Bodenhöhe statt am Knöchel (Fußspitze kippt beim Vorschwingen in den Boden). Ergebnis vorher: Gang einseitig, rechter Fuß hob nur 11 cm und lag 63 % des Zyklus am Boden.
- Fix in `PlayerAvatar._match_silhouette` / neu `_prepare_legs`: Hüftgelenke auf gleiche Tiefe (Bein-Mesh wandert mit), Fuß-Drehpunkt auf Knöchelhöhe (Verhältnis wie UAL, ~0,1 m), Füße um die Hochachse nach vorn, `motion_scale` = Hüfte über Sohle. Neu `_scan_rest()` (Vertex-Scan, auch für `_fit_height`). Jetzt symmetrisch, Fuß hebt im Gehen 22–25 cm.
- Gehen: kein Jog mehr. Eigener Clip `derelict/Walk` (`_build_stride_clip`: Bein-Schwung von `Walk` × `walk_stride_scale` 1,3) → gemessen 1,3 m/s, Rutschen ~0. **`Player.walk_speed` 3,0 → 2,0 m/s** (3 m/s ist Lauftempo; mit 2,0 läuft der Clip ×1,54). Spezifikation und P1-Test angepasst. Stimulus-/Lauscher-Tests unverändert grün.
- Tempi neu gemessen (Fußpunkt am Boden): Schleichen `Crouch_Fwd` 0,8 m/s (verstärkter Schwung hob in der Hocke den Standfuß, verworfen), Sprint-Clip ist ~8,8 m/s schnell; `sprint_clip_speed` 7,5 als Kompromiss (voll angepasst wäre Zeitlupe), kurzer Rest-Rutsch beim Aufsetzen.
- Tests: neue P2-Checks (Beine symmetrisch/Füße vorn/Knöchelhöhe, Gehen = Geh-Clip ≤ ×1,8). Betroffen: p1 impact 31/31, p2 90/90, p3a impact 18/18. Kein Voll-Lauf, kein Export, nichts committet.
- Bilder: `screenshots/player_walk_fixed_sheet.png`, `player_sneak_fixed_sheet.png`, `player_rest_original_front.png` vs. `player_rest_fixed_front.png`.
- Offen: Schrittgeräusch-Takt (`step_length` 1,3 m) passt nicht mehr zur Animation (echte Schrittlänge jetzt ~0,85 m); Angleich ändert die Lärm-Balance, daher nicht angefasst. Sprint in Bewegung im Spiel ansehen.

## 2026-12-14 – Exporte Windows, Linux, macOS (Thread „Exporte für alle drei Plattformen")
- Builds: `build/DERELICT/DERELICT.exe` (293 MB), `build/DERELICT_Linux/DERELICT.x86_64` (258 MB), `build/DERELICT_macOS/DERELICT.zip` (163 MB, enthält `DERELICT.app`). Alle drei aus Godot 4.7.2 Release-Templates, PCK eingebettet (Mac: PCK in `Contents/Resources`).
- Sicherungen: alte EXE → `build/DERELICT/DERELICT_2026-12-13_2310.exe`; alte Linux-Version samt `.part`-Teilen und `LINUX_ZUSAMMENSETZEN.bat` → `build/DERELICT_Linux/alt_2026-12-11_1505/` (Teile passten nicht mehr zur neuen Datei).
- Neu: Export-Preset „macOS" (`preset.2`): Universal (Intel + Apple Silicon), Bundle-ID `io.derelict.game`, Version 0.2, gleicher Ausschlussfilter wie Windows/Linux. Dafür `project.godot`: `rendering/textures/vram_compression/import_etc2_astc=true` (Apple Silicon braucht ETC2/ASTC; Windows/Linux-Exporte bleiben S3TC/BPTC, Import dauert etwas länger).
- Mac: nur ad-hoc signiert (Godot-intern), **nicht notarisiert** (dafür bräuchte es Apple-Developer-Konto). Auf dem Mac: ZIP entpacken, Rechtsklick auf `DERELICT.app` → Öffnen (bzw. Systemeinstellungen → Datenschutz & Sicherheit → „Trotzdem öffnen"), notfalls `xattr -dr com.apple.quarantine DERELICT.app`. Nicht auf einem echten Mac getestet.
- Linux: nach dem Kopieren `chmod +x DERELICT.x86_64`. Nicht auf Linux getestet (kein WSL hier).
- Exportfilter: `tools/export_usage.gd` unverändert 567. Case-Mismatch-Warnungen beim Import betreffen nur ausgeschlossene Rohpakete (MegaKit, SciFi Essentials, Universal Base Characters).
- Tests (Voll, vor und nach der `project.godot`-Änderung): all 49/49, p2 88/88, art 18/18, restart ok, menu 2/2. EXE: all 49/49, p2 88/88, startet im Fenster. Nichts committet.

## 2026-12-14 – Spielerfigur: Fuß hängt nicht mehr nach, Wurf-Hand gerade (Thread „Fuß- und Handanimation")
- Ursache Fuß: Die Clips (UAL) drehen relativ zur Ruhehaltung des UAL-Modells. Die Beine des Anzugs stehen in der Ruhe gebeugt/schräg (rechter Oberschenkel 22° nach vorn, Unterschenkel 13° nach hinten), Import-`fix_silhouette` geht für Beine nicht (Füße hängen im Quaternius-Rig an „Root"). Die Abweichung steckte in jeder Pose: Knie zu hoch, Fuß baumelt hinterher, kurzer Schritt. Dazu Gleiten: `walk_clip_speed` 1,6 statt gemessen ~1,0 m/s, Spieler geht 3 m/s, Abspieltempo bei 1,5 gekappt → Standfuß rutschte mit.
- Fix: `PlayerAvatar._match_silhouette()` gleicht beim Laden Beine, Arme, Hände, Daumen an die Ruhehaltung des UAL-Skeletts an (Gelenke verschieben, Rest-Achsen bleiben, Skin-Bindungen umgerechnet, Skin dupliziert; Füße behalten ihre Lage, Hüft-`motion_scale` + gewonnene Beinlänge). Export `match_source_silhouette`.
- Tempo: Clip-Tempi gemessen (Walk 1,0, Jog 3,4, Sprint 5,0, Schleichen 0,75 m/s); normales Gehen (≥ `jog_threshold` 2 m/s) zeigt jetzt `Jog_Fwd`, `speed_scale_max` 2,1. **Annahme:** Jog-Optik statt hektischem Walk-Clip; Alternative wäre langsameres `walk_speed`.
- Hand: Wurf-Clip war ein Zauber-Clip mit nach hinten abgeknickter, offener Hand. Neuer Clip `derelict/Throw` (`_build_throw_clip`): Handgelenk gerade, Finger locker aus `Walk`. Handgelenk-Richtung jetzt wie UAL (vorher 16–19° daneben).
- Tests: neue P2-Checks (Ruhehaltung Beine/Hände < 3°, Clip-Tempo passt zur Geschwindigkeit, Wurf mit gerader Hand). Betroffen p2 88/88; voll: all 49/49, p2 88/88, art 18/18, restart ok, menu 2/2.
- Bilder: `screenshots/player_walk_before/after/reference_ual.png`, `player_throw_before/after.png`, `player_sprint_after.png`, `player_sneak_after.png`. Kein Export, nichts committet.
- Offen: `--ui=player_close --anim=…` übernahm im Screenshot-Modus weder Kamera noch Clip (nicht untersucht). Rucksack sitzt weiter hoch.

## 2026-12-13 – Navmesh-Loch bei Seed 5 behoben + neue EXE (Thread „Navmesh-Loch Engineering")
- Ursache: (1) `SliceDressing` kannte die Theme-Deko (Wand-/Eckmöbel aus `_build_decor`) nicht und stellte Möbel darauf/daneben → überlappende Möbel und schmale Nischen (~1,2 m) an der Nordwand. (2) Die Navmesh-Konturvereinfachung (`edge_max_error` Standard 1,3 Zellen) zog Kanten in solchen Nischen bis auf ~0,3 m an Hindernisse. Bei Seed 5: Nische neben der Theme-Deko bei 54,5/6,2 in Engineering.
- Fix: `GrayboxLevel.decor_cells` (von Wand-/Eckdeko belegte Zellen), `SliceDressing._blocked_cells` hält sie frei. Neues Export `GrayboxLevel.nav_edge_max_error` = 0,6 (Gruppe Navigation). Nur mit (1) scheiterten noch 34 von 300 Seeds, mit beidem 0 von 300.
- Folge: Demo-Ausbau stellt je nach Seed etwas weniger Möbel (Seed 1: 19), da belegte Wandstücke wegfallen.
- Test: neuer P2-Check „STUCK Navmesh ohne Löcher für Seeds 1–30" (Kopie der Karte bei y −50 je Seed, `STUCK_NAV_SEED_COUNT`); Lochmeldungen nennen jetzt Pfad, Lage, Ebene und Größe des Körpers (`_describe_body`).
- Tests: all 49/49, art 18/18, restart ok, menu 2/2, p2 85/85 (Seeds 1, 3, 5, 10, 13, 1111); Stuck-Langlauf 300 s Seeds 3/5/10/13: längster Stillstand 0,5 s.
- Export: `tools/export_usage.gd` (unverändert 567), vorherige EXE gesichert als `DERELICT_2026-12-13_2246.exe`, neue `build/DERELICT/DERELICT.exe` (293 MB): p2 85/85 (Seed 5), startet im Fenster. Nichts committet.
- Offen: alte EXE-Sicherungen (6 Stück, je ~290 MB) bei Bedarf löschen.

## 2026-12-13 – Testplan: gezielte Tests statt immer alles (Thread „Testplan")
- Neu: `docs/TESTPLAN.md` (Regeln Unit/Betroffen/Voll, Checkliste Betroffenheitsanalyse, Matrix System → abhängige Systeme → Tests). `scripts/debug/test_catalog.gd` (`TestCatalog`): 35 Systeme, Abhängigkeiten, Datei-Regeln, alle 39 Testfunktionen + restart/menu getaggt.
- Runner: Auswahl per `--test=unit:<sys>`, `--test=impact:<sys>`, `--test=<test-id>`, `--suite=p1|p2|art`; Aufrufe all/p2/art/restart/menu/stuck unverändert. `Main.is_slice_map()`/Runner-Wahl über `TestCatalog.current_suite()`.
- Werkzeuge: `tools/test_impact.gd` (git diff bzw. `--files=` → Systeme → Vorschlag; `--select=`, `--matrix`), `tools/run_tests.ps1` (`-Files`, `-Select`, `-Run`, `-Full`, `-Depth 2`).
- Tests einzeln lauffähig gemacht (versteckte Abhängigkeit von der Reihenfolge): `_test_radio`, `_test_locker`, `_test_catch` schalten die KI selbst ein; `_test_escape_and_power` holt Sicherung/Werkzeug selbst, falls nicht im Inventar. Im vollen Lauf ändert sich nichts.
- Annahmen: „Über Ecken“ = direkt abhängige Systeme (Tiefe 1, `-Depth 2` optional); kritisch = `core`, `level_graybox`; ab 75 % Treffern einer Suite läuft die ganze Suite. Matrix bei neuen Systemen nachziehen.
- Tests: alle 39 Tests einzeln grün; Beispiel `-Files scenes/items/thrown_bottle.gd -Run`: p1 26/26, p2 56/56 (17 s). Voller Lauf (`-Full`): all 49/49, p2 84/84, art 18/18, restart ok, menu 2/2 (ca. 30 s). Nichts committet.

## 2026-12-13 – Ladebildschirm + schnelleres Laden „Neuer Run" + neue EXE (Thread „Ladezeit Neuer Run")
- Gemessen (`-- --profile-load=SEEDS`, Phasen per `LoadTimer`): vorher erster Run 3,7–3,9 s (Ressourcen 0,8 s, erster 3D-Frame 2,2–2,4 s), jeder weitere 2,1 s (Ressourcen 1,3 s, weil die Spielszene beim Zurück ins Menü freigegeben und neu geladen wurde). Level-Aufbau selbst nur ~0,2 s, Navmesh-Bake ~6 ms; alle Seeds gleich.
- Neu: Autoload `SceneLoader` + `scenes/ui/loading_screen.tscn` (Menü-Stil, Status/Tipps DE/EN `LOADING_*`, Balken, sanftes Glühen ohne Blitze, schluckt Eingaben). Menü lädt `main.tscn` beim Öffnen im Hintergrund vor (ohne Sub-Threads, die gaben gelegentlich Parse-Fehler) und behält sie; Neuer Run, Run mit Seed und Neustart vom Run-Ende laufen darüber. Baum pausiert, Level baut seine Schritte über mehrere Frames (`GrayboxLevel.build_in_steps`/`build_finished`, Main wartet), Spielkamera zeichnet erst danach, dann Ausblenden.
- Nachher (Projekt und EXE): weitere Runs/Neustart ~0,2 s + 0,35 s Ausblenden (vorher 2,1 s); erster Run einer Sitzung ~2,9 s, davon ~2,2 s ein einmaliger Renderer-/Shader-Start im ersten 3D-Frame (nicht vermeidbar ohne Shader-Vorwärmen; Balken steht dann bei 90 %). Sonst längster Frame mit Ladebildschirm ~0,1–0,18 s.
- Tests/Automatik unverändert synchron (`SceneLoader.is_active()` aus bei --test/--shot/--bench). Alien-/Spiellogik nicht angefasst.
- Tests: all 49/49, art 18/18, restart ok, menu 2/2, p2 84/84 (Seeds 1–4, 6–8); Lade-Profil 0 Fehler. **Seed 5 scheitert an „STUCK Navmesh läuft nicht durch Hindernisse" (Möbel in Engineering bei 54.5/6.75) – auch mit dem alten Level-Aufbau, also vorbestehend** (zufälliger Seed trifft das ca. 1 von 3 Läufen).
- Export: `build/DERELICT/DERELICT.exe` (293 MB), vorherige gesichert als `DERELICT_2026-12-13_2125.exe`, Exportfilter unverändert (567). EXE: Lade-Profil 0 Fehler, p2 84/84 (seed 1), all 49/49, startet im Fenster. Screenshot `screenshots/loading_screen_de.png`.
- Offen: Shader-Vorwärmen (z. B. beim Spielstart hinter dem Splash) könnte die 2,2 s des ersten Runs noch verstecken; Seed-5-Navmesh-Loch. Nichts committet.

## 2026-12-13 – Phase 3 ausgearbeitet (Thread „Phase 3 ausarbeiten und in Pakete teilen")
- Neu: `docs/DERELICT_Phase3.md` (Entwurf): Ziel, Umfang, Abgrenzung zu Phase 2, Bestand, P3-01 bis P3-26 mit Abhängigkeiten, Prüfungen und Reihenfolge, Gates 3a/3b/3c, neue Tests. `docs/DERELICT_Phase2.md` (lag nur als Upload vor) in `docs/` abgelegt. Verweise in Spezifikation (Roadmap Phase 3) und README.
- Entscheidungen Spieleautor: Teilphasen 3a/3b/3c mit eigenem Gate; alle 11 Sektionen; 3 Varianten je Sektion; echte Decks mit Aufzügen; Gesundheit nur gegen Umwelt (Alien tötet sofort); alle 15 Items; EVA-Außenbereich; Reaktor mit eigener Notkapsel; 8-Bein-Lauscher bleibt bis Phase 4; Ausdauer/Batterie in Phase 3 ohne Balken; ca. 36 Lore-Dokumente DE/EN, Audio-Logs als Text.
- Folgefragen F1–F8 entschieden: 3 Decks (oben Brücke/Quartiere/Labor/Hydroponik, Mitte Medbay/Life Support/Engineering/Reaktor, unten Hangar/Kapseldeck/Schleuse); Aliens über Treppen, Aufzüge nur Spieler; Drohnen harmlos, kreischen; Anzüge 20 % langsamer, laut, kein Sprint; **kein Questlog** (Ziel-Panel entfällt), alle Fluchtwege ab Start spielbar, nur Hinweise in der Welt; Life Support schottet 60 s ab; Alien reiner Zufall; P3-01 bis P3-26.
- Offen: mit „Vorschlag“ markierte Werte gegenlesen. Phase-2-Gate (Playtest, Art-Gate, Steam Deck, Funkspruch) bleibt Voraussetzung.
- Kein Spielcode geändert, nichts committet, kein Export.

## 2026-12-13 – Lauscher bleibt nicht mehr hängen + neue EXE (Thread „Spinne bleibt hängen")
- Reproduziert per Langlauf (`--test=stuck --seed=N [--sim=600]`, KI an, Spieler im Schacht): vorher Stillstände bis 155 s, die nur ein neues Geräusch/der Director löste (Patrol/Investigate haben keinen Timeout).
- Ursachen: (1) Navmesh-Bake schnitt bei 2 m ab (Filter 3 m ab -1 m) → Generatorblock/Trafo (2,2 m) wurden „hohl“ gebacken, Navmesh lief mitten durch. (2) Deko-Kollision (Ebene 6) blockiert das Alien, war aber nicht im Bake (falsche Maske, Körper nicht unter der NavigationRegion). (3) Pfade schneiden Türrahmen-Ecken (Rasterung) und Kapsel-Fugen zwischen Bodenkisten klemmen.
- Fix: Bake-Höhe = Wandhöhe − 0,15 m, Maske World|Deko, Deko-Körper unter `nav_region`. Alien-Kapsel r 0,5 → 0,42 (Navmesh-Radius bleibt 0,5; Schacht 0,76 m bleibt zu eng). Verschlossene Türen lösen keine Tür-Pause mehr aus.
- Stuck-Erkennung in `Alien._move` (`@export_group("Stuck")`): < 0,3 m in 1,5 s trotz Ziel → seitlich/zurück aufs Navmesh ausweichen (an Bodenfugen 6 cm anheben) und Pfad neu; nach 2 Versuchen ohne kürzeren Restweg Ziel aufgeben → Zustand wählt neu. Hör-/Sichtlogik unverändert.
- Tests: neuer P2-Block „STUCK“ (Navmesh ohne Löcher, erzwungenes Festklemmen, freie Patrouille). `--test=p2` 84/84, `--test=all` 49/49, art 18/18, restart ok, menu 2/2; Langlauf 8 Seeds × 10 min: längster Stillstand 1,5 s.
- Export: `build/DERELICT/DERELICT.exe` (293 MB), vorherige gesichert als `DERELICT_2026-12-13_2124.exe` (Stand mit Arm-Fix). Exportfilter neu erzeugt (unverändert 567). EXE: p2 84/84, startet im Fenster.
- Offen: P1-Test „Search wählt zufällig“ ist statistisch wackelig (2 Spinde, Grenze 60 %, einmal 121/200) – nicht von dieser Änderung. Navmesh-Inseln auf Kryokammern/Kapsel harmlos. Nichts committet.

## 2026-12-13 – Arme der Spielerfigur repariert + neue EXE (Thread „Spielermodell ohne Arme")
- Ursache: Die SpaceSuit-Ruhepose hat hängende Arme, die UAL-Clips setzen eine T-Pose voraus. Die Clip-Drehungen wurden relativ zur hängenden Ruhepose angewandt und haben Ober-/Unterarme in den Rumpf gedreht (Arme schienen zu fehlen). Meshes, Materialien, Sichtbarkeit waren in Ordnung.
- Fix: Import von `quaternius_spacesuit.glb` mit `retarget/rest_fixer/fix_silhouette/enable` (Arme → T-Pose). Beine per `fix_silhouette/filter` ausgenommen (sonst knicken Unterschenkel/Füße weg, weil die Füße im Quaternius-Rig an „Root" hängen). Kein Code geändert.
- Neue P2-Prüfung „Arme in T-Ruhepose" (`ARM_TPOSE_TOLERANCE`). Screenshots `screenshots/player_arms_Walk.png`, `player_arms_Idle_Torch.png`; geprüft auch Sprint, Schleichen, Wurf, Taschenlampe.
- Export: `build/DERELICT/DERELICT.exe` (293 MB), vorherige gesichert als `DERELICT_2026-12-13_1643.exe`. Exportfilter unverändert aktuell (567 Dateien).
- Tests: Projekt `--test=all` 49/49, `--test=p2` 80/80, `--test=art` 18/18; EXE `--test=all` 49/49, `--test=p2` 80/80, startet im Fenster (Vulkan), nach 12 s beendet.
- Offen: Rucksack sitzt recht hoch (fast Helmhöhe), `backpack_offset` ggf. senken; alte EXE-Sicherungen bei Bedarf löschen. Nichts committet.


## 2026-12-13 – Neue Windows-EXE mit eigenen Modellen (Thread „EXE exportieren")
- Export: `build/DERELICT/DERELICT.exe` (286 MB, Preset „Windows Desktop“) mit gedrehter Spielerfigur, lauteren Schritten und eigenen Modellen. Vorherige EXE gesichert als `build/DERELICT/DERELICT_2026-12-13_1610.exe`.
- `tools/export_usage.gd` gelaufen: 567 Dateien ausgeschlossen (neu: Mine/Tasse-Modelle und Trim_03-Texturen der Items), Liste in beide Presets übernommen (`exclude_filter`).
- Tests im Projekt und mit der EXE: `--test=all` 49/49, `--test=p2` 79/79. EXE startet im Fenster „DERELICT“, nach 12 s beendet.
- Offen: alte Sicherungen in `build/DERELICT/` bei Bedarf löschen; Linux-Build nicht neu exportiert. Nichts committet.

## 2026-12-13 – Spielerfigur gedreht, Schritte lauter, eigene Modelle statt Platzhalter (Thread „Spielermodell und Platzhalter")
- Spielerfigur: `PlayerAvatar.model_yaw_deg` 0 → 180 (nach dem Retargeting blickt das Profil nach +Z, der Spieler nach -Z). Rucksack sitzt jetzt hinten. Neue P2-Prüfung „blickt nach vorn" (linke Schulter bei -X, Rucksack hinter der Brust); `--ui=player_close` setzt die Kamera relativ zur Blickrichtung (`--back` = von hinten).
- Schritte: `Player.step_volume_boost_db` = +2,5 dB auf alle Untergründe, nur Klang (Lauscher-Reize unverändert).
- Eigene Modelle (keine brauchbaren freien CC0-Modelle für Kryokammer/Kapsel/Generator gefunden; OGA nur .blend, Poly Pizza Comic-Stil CC-BY): `scripts/art/proc_mesh.gd` (gefaste Kisten, Drehkörper, Zylinder, Schläuche) + `tools/model_build.gd` (headless `-s`) schreiben ArrayMeshes nach `assets/models/derelict/meshes/`; Szenen verweisen darauf, zur Laufzeit wird nichts gebaut. `tools/model_preview.gd` rendert Vorschaubilder. Neue Materialien `cryo_glass`, `frost_glass`, `bottle_glass`, `screen_amber`, `glow_warm`, `lamp_red`, `cryo_occupant`, `ceramic`.
- Ersetzt: Kryokammern (`CryoPod`, Kollision 0,9 m < Sichthöhe 1 m → man sieht darüber; Startkammer offen/leer, andere mit Gestalt unter Frostglas), Rettungskapsel (Rumpf, Luke +X, Bullaugen, Düse, Startwiege, Versorgungsschlauch), Startkonsole, Engineering-Maschinen (`LevelTheme.machine_models`: Generatorblock 9×5 m, Transformator 2×2 m, Kollision bleibt die Kiste, Schatten über unsichtbare Kiste), Funkgerät (Item + abgelegt), Flasche (Item + Wurf, schwacher Schimmer statt Leuchten).
- Tests: `--test=p2` 79/79 (neu: Blickrichtung, Kryokammer-Sicht, Maschinenmodelle), `--test=all` 49/49, `--test=art` 18/18 (keine neuen Verstöße), restart ok, menu 2/2. Screenshots `screenshots/player_spacesuit_front|back.png`, `modelle_*.png`.
- Offen: Vor dem nächsten EXE-Export `tools/export_usage.gd` laufen lassen (Mine/Tasse-Modelle der Items jetzt ungenutzt). Generatorblock verdeckt von vorn etwas mehr als die alte Kiste (nur Schaltschränke werden geschnitten) – im Spiel ansehen. Art-Check zählt die eigenen .res-Meshes nicht (Budgets eingehalten: max. 7.824 Dreiecke).

## 2026-12-13 – Neue Windows-EXE (Thread „Neue EXE bauen")
- Export: `build/DERELICT/DERELICT.exe` (277 MB, Preset „Windows Desktop“) mit räumlicher Spind-Ansicht, SpaceSuit-Spielermodell und Schrittgeräuschen je Untergrund. Alte EXE gesichert als `build/DERELICT/DERELICT_2026-12-11.exe`.
- Exportfilter war schon aktuell (SpaceSuit drin, Superhero ausgeschlossen), nicht neu erzeugt.
- Tests im Projekt und mit der exportierten EXE: `--test=all` 49/49, `--test=p2` 76/76. EXE startet im Fenster (Vulkan, Radeon RX 9070 XT), nach 12 s beendet.
- Offen: `EXE_ZUSAMMENSETZEN.bat` stammt aus der Teile-Übertragung und wird lokal nicht gebraucht; Linux-Build nicht neu exportiert. Nichts committet.

## 2026-12-13 – Neues Spielermodell: SpaceSuit (Thread „Neues Spielermodell finden")
- Geändert: Spielerfigur = „SpaceSuit"/Astronaut aus Quaternius *Ultimate Modular Men* (CC0, `assets/models/player/spacesuit/quaternius_spacesuit.glb`, 10,5k Dreiecke) statt umgefärbtem Superhero-Körper. Clips weiter aus `UAL1_Standard.glb`.
- Retargeting beim Import: beide glb mit BoneMap auf `SkeletonProfileHumanoid` (`resources/art/retarget/*_bone_map.tres`), Rest-Fixer an, Skelett heißt `%GeneralSkeleton`. UAL1 wird nur vom Spieler benutzt, daher direkt umgestellt (keine Kopie).
- `player_avatar.gd`: `_conform_to_profile()` hängt Knochen an die Profil-Eltern (Quaternius-Rig: Beine an „Body", Füße als IK-Ziele an „Root" → sonst kleben die Füße am Boden und die Hüfte schwebt), `_fit_height()` misst die geskinnten Vertices (`target_height` 1,8 m), `model_yaw_deg` jetzt 0. Anzugfarben per `PaletteRemap` je Material (`SUIT_TINTS`: Schale medbay_plastic, dunkel anthracite, Akzent band_ochre, Visier rubber). Rucksack an `UpperChest`.
- Neu: Screenshot-Option `--anim=Clip@Sekunde` (mit `--map=slice --ui=player_close [--back]`), P2-Prüfung „SpaceSuit retargetet". Screenshot `screenshots/player_spacesuit.png`.
- Annahmen: Eigene 24 Clips des SpaceSuit bleiben ungenutzt; Superhero_Male bleibt als Datei liegen (nicht mehr exportiert).
- Offen: Füße im Idle leicht nach außen gedreht; Rucksack-Versatz evtl. nachjustieren; im Spiel ansehen.
- Tests: `--test=p2` 76/76, `--test=all` 49/49, `--test=restart` ok, `--test=menu` 2/2, `--test=art` 18/18 (neuer Verstoß Barrel2 stammt aus dem Möbel-Ausbau, nicht vom Spieler).

## 2026-12-13 – Spind-Ansicht räumlich (Thread „Spind-Ansicht räumlich gestalten")
- Geändert: `HidingSpot` baut Korpus und Tür zur Laufzeit als echte Geometrie (`_get_body_mesh`/`_get_door_mesh`, Meshes zwischen allen Spinden geteilt): Korpus vorn offen mit Innenwänden, Ablage und Hakenleiste; Tür mit 6 echten Lüftungsschlitzen (Maße als @export, Gruppen Geometry/Vent slits). Raumlicht fällt durch die Schlitze, Schatten-Proxys übernehmen die neue Form. Schwaches Innenlicht (`interior_light_energy` 0.2) nur bei besetztem Spind.
- `CameraRig`: Auge sitzt im Spind hinter der Tür, Kopf dreht um den Hals (Parallaxe), lehnt zur Seite, beugt sich an die Schlitze, Atem-Heben/-Nicken, leichtes Schwanken, Einsinken beim Einsteigen, Klemmung an die Innenwände; near 0.02 im Spind; Maus wird beim Einsteigen auf die Mitte gesetzt. Blickwinkel 60°/24°, FOV 72.
- HUD: Streifen-Overlay `locker_slits.gdshader` ersetzt durch weiche Vignette `locker_vignette.gdshader` (alte Datei ungenutzt, kann weg).
- `VisionCone._seen_from_locker` ignoriert die Kollisionsbox des eigenen Spinds (Kamera sitzt jetzt darin). Alien-Sicht/-Gehör unverändert.
- Tests: `--test=all` 49/49, `--test=p2` 75/75, restart ok, menu 2/2, art 18/18. Screenshots `screenshots/spind_innen_graybox*.png`.
- Offen: P2-Shot-Modus (`--map=slice`) kennt kein `--pose=locker`; Ablage nur bei mehr Nicken sichtbar; Feintuning im Spiel.

## 2026-12-13 – Schrittgeräusche je Untergrund (Thread „Schrittgeräusche je nach Untergrund")
- Neu: Resources `FootstepSurface` (Klang gehen/schleichen, dB-Versatz, Tonhöhe, Lauscher-Faktor) und `FootstepSurfaceMap` (Schacht > Raum > Sektion > Standard), Daten in `resources/audio/footsteps/`. `GrayboxLevel.footstep_surfaces` + `get_floor_surface(pos)`; Main gibt dem Spieler `floor_surface_provider`.
- Slice: Medbay = Fliesen (leiser, Lauscher ×0,9), Engineering = Riffelblech, Korridore/Kapseldeck = Bodenplatten (alte Metall-Aufnahmen), Wartungsschacht = Gitterrost (klappert, +2 dB, Lauscher ×1,3). Graubox ohne Map = alter Klang, Reize unverändert.
- Takt: Schrittlänge je Gangart (Schleichen 0,8 m, Gehen 1,3 m, Sprinten 1,7 m), kein Schritt im Stand, erster Schritt nach halber Schrittlänge. Reizstärke = Gangart × Untergrund-Faktor (× Lärmzone wie bisher), Labels unverändert.
- Sounds: 30 WAVs (`player_step_tile|plate|grate[_soft]_NN.wav`) aus den CC0-Aufnahmen von Thimras/GboxMikeFozzy abgeleitet, plus Synthese-Schichten; Werkzeug `tools/footstep_render.py` (Python, numpy/scipy, fester Seed). Synthetische Rückfälle in `Sfx`. LICENSES.md + asset_credits.json ergänzt.
- Entscheidung: Kenney/OpenGameArt waren aus der Arbeitsumgebung nicht erreichbar, daher Ableitung statt neuer Pakete. Echte Gitter-/Fliesen-Aufnahmen (z. B. Kenney „Impact Sounds", CC0) können später einfach in `Sfx.BANK` getauscht werden.
- Tests: neuer P2-Block „STEP" (Untergrund je Raum, Klang je Untergrund/Gangart, Reizstärke, Takt).
- Offen: Lautstärken im Spiel probehören; ggf. Schritte mit der Laufanimation synchronisieren.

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
