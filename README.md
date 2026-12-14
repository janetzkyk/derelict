# DERELICT – Phase 2 Vertical Slice (Phase-1-Graubox bleibt erhalten)

Survival-Horror in Godot 4.7.2 (Forward+), umgesetzt nach `DERELICT_Spezifikation.md`, Aufgaben P1-01 bis P1-10.
Du bist allein auf der DERELICT. Der **Lauscher** ist blind, hört aber alles. Verstecken, ablenken, fliehen.

> **Für alle Threads:** Vor Arbeitsbeginn `INFO.md` lesen, nach Abschluss dort kurz eintragen (Datum, Thema, Änderungen, Entscheidungen, Offenes; neueste oben).

> **Pläne:** Phase 2 `docs/DERELICT_Phase2.md`, Phase 3 (Entwurf, P3-01 bis P3-26, Teilphasen 3a/3b/3c) `docs/DERELICT_Phase3.md`.

## Starten

- **Fertige Version:** beim ersten Mal `build/DERELICT/EXE_ZUSAMMENSETZEN.bat` doppelklicken (die .exe kommt wegen der Dateigröße in mehreren Teilen an und wird daraus zusammengesetzt), danach `build/DERELICT/DERELICT.exe`.
- **Aus dem Editor:** Godot 4.7.2 öffnen, `project.godot` importieren, F5.

## Phase 2 (P2-01 bis P2-18)

**Start:** Neuer Run startet jetzt auf der **Slice-Karte** (Medbay → Korridor A → Engineering → Korridor B → Kapseldeck, dazu ein Wartungsschacht). Die alte Graubox-Karte bleibt für Tests: `-- --map=graybox`.

**Ziel eines Runs:** Strom ins Kapseldeck leiten (Engineering, 5 s halten, laut) → Startcode finden (Dokument im Büro, Keycard nötig) → Kapsel reparieren (Sicherung + Werkzeug) → Start auslösen und 60 s im Kapseldeck überleben.

| Aufgabe | Umsetzung (wichtigste Dateien) |
| --- | --- |
| P2-01 Assets | `assets/models|materials|textures|decals|hdri|audio`, Lizenzen in `assets/LICENSES.md`, Regeln in `assets/IMPORT_RULES.md` |
| P2-02 Licht | `scenes/main/environment_controller.gd` (AgX, SSAO, volumetrischer Nebel, Glow), Stufen `resources/quality/quality_{low,medium,high}.tres` (`QualityPreset`), ReflectionProbe je Raum, Boden-Decals (Platzhalter) |
| P2-03 Module | `scenes/levels/modules/*.tscn` (`RoomModule`, Andockpunkte `door_*`/`vent_*`), `scenes/levels/slice/slice_layout.gd` |
| P2-07 Strom | Autoload `PowerGrid`, `power_console`, `fuse_box`, Türen/Licht je Sektion |
| P2-08 Items | Taschenlampe, Batterie, Medkit (stillt Erschöpfung, 3 s), Sicherung, Werkzeug, Keycard, Questtasche |
| P2-09 Dokumente | 8 `LoreDocument`s, Ansicht pausiert nicht, Archiv im Hauptmenü (`user://archive.cfg`) |
| P2-10 Flucht | `resources/escapes/escape_pod.tres`, `EscapeManager`, Bestätigung „Das wird laut. Fortfahren?" |
| P2-11 Director | Autoload `Director`: Spannung 0–100, schickt den Lauscher in die Nähe, nie auf die genaue Position |
| P2-12 Audio | Busse SFX/Music/Ambience/Voice/UI/Jumpscare (Limiter)/RoomReverb, Hall je Raum, Dämpfung durch Wände, Atmosphäre je Sektion. Herzschlag/Atmung **nur im Spind** (deine Entscheidung) |
| P2-13 Koop-Vorbereitung | Autoload `Net`, `request_*`-Methoden am Spieler, Bericht `docs/KOOP_RPC_BERICHT.md` |
| P2-14 Menüs | Pausenmenü, Einstellungen (`scenes/ui/settings_panel.tscn`), Archiv, Blitz-Hinweis beim ersten Start, Run-Ende mit Statistik (Tod und Sieg) |
| P2-15 Performance | Linux-Preset, FPS-Messung je Raum `-- --bench` |
| P2-16 Playtest | `user://playtest/runs.csv` + Fragebogen am Run-Ende |
| P2-17 Lauscher | `scenes/enemies/alien/procedural_rig.gd`: Spinnen-Modell `assets/models/lauscher/spider.fbx` (Quaternius, CC0), 8 Beine mit eigenem Bein-Löser `SpiderLegIK` (Knie immer oben, Fußglied schräg auf dem Boden, Schritte halten jeden Fuß in Reichweite; ohne Modell: Platzhalter mit 6 Beinen und `TwoBoneIK3D`), Fußziele per Raycast, Dreifuß-Gang, `LookAtModifier3D` am Kopf, Wippen, Zucken, Gangart je Zustand |
| Neuer Look | Forschungsschiff mit Bio-Unfall: `wall_cutaway.gdshader` (Modus `use_biotech`: helle Laborplatten mit Leuchtband, stellenweise organischer Befall, Cutaway bleibt), `floor_biotech.gdshader`, Deko aus MegaKit/Essentials über `LevelTheme` (`wall_props`, `wall_accents`, `corner_props`). Spielerfigur: `scenes/player/player_avatar.gd` (Superhero Male + UAL-Animationen, Platzhalter-Anzug) |
| P2-18 Jumpscare | `scenes/fx/jumpscare.tscn`: Einfrieren → Stille → Schnitt → Vorstoß + Wackeln + Blitz + Verzerrung + Schrei → Schwarz → Run-Statistik |

**Szenenbaum Main (neu dazu):** `WorldEnvironment` (EnvironmentController), Level (zur Laufzeit), `Jumpscare`, `PauseMenu`, `DeathScreen` (Run-Ende), `PlaytestLog`, `Questionnaire`, `SectionAmbience`.

**Neue Einstellungen in `project.godot`:** Autoloads `Net`, `PowerGrid`; Aktionen `pause`, `drop_item`, `debug_jumpscare`; Bus-Layout `resources/audio/default_bus_layout.tres`.

### Tests gezielt statt komplett (Testplan)

Nicht jede Änderung braucht alle Suiten: Regeln, Betroffenheitsmatrix und Checkliste stehen in [docs/TESTPLAN.md](docs/TESTPLAN.md). Kurz: `--test=unit:<system>` während der Arbeit, `--test=impact:<system> --suite=p1|p2|art` bzw. `.\tools\run_tests.ps1 -Files <dateien> -Run` zum Abschluss, voller Lauf (`.\tools\run_tests.ps1 -Full`) vor jedem EXE-Export. Systeme, Abhängigkeiten und Test-Tags: `scripts/debug/test_catalog.gd`. Die bisherigen Aufrufe unten gelten unverändert.

### Phase 2 selbst testen

```
Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=p2       # 71 Prüfungen P2 (inkl. DEMO)
Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=all      # 49 Prüfungen P1 (Graubox)
Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=restart  # Speicher über 12 Neustarts
Godot_v4.7.2-stable_win64.exe --path . -- --bench --quality=low --resolution 1280x800       # FPS je Raum
Godot_v4.7.2-stable_win64.exe --path . -- --shot=bild.png --room=ROOM_ENGINEERING --ui=doc  # Screenshot (ui: doc/confirm/pause/end/alien/jumpscare)
Godot_v4.7.2-stable_win64_console.exe --path . -- --profile-load=1111,2222,3333                 # Ladezeit je Phase + Ladebildschirm-Prüfung (mit Grafikkarte)
```

**Laden / Ladebildschirm:** „Neuer Run", „Run mit Seed" und der Neustart vom Run-Ende-Bildschirm laufen über den Autoload `SceneLoader` (`scripts/autoloads/scene_loader.gd`). Das Hauptmenü lädt `main.tscn` beim Öffnen im Hintergrund vor (`ResourceLoader.load_threaded_request`, ohne Sub-Threads, die gaben gelegentlich Ladefehler), der SceneLoader behält die Szene danach. Beim Start erscheint sofort `scenes/ui/loading_screen.tscn` (Stil wie das Menü, Status + Tipp über `LOADING_*`-Übersetzungen); der Baum ist pausiert, das Level baut seine Schritte über mehrere Frames (`GrayboxLevel.build_in_steps`), die Spielkamera zeichnet erst am Ende (der erste 3D-Frame einer Sitzung kostet ~2 s Renderer-/Shader-Start, der Balken steht dann bei 90 %). Test-, Screenshot- und Bench-Läufe laden wie bisher direkt und synchron. Phasen misst `LoadTimer` (`scripts/core/load_timer.gd`), den Profil-Lauf steuert `scripts/debug/load_profile.gd` (`--profile-menu-wait=SEK`, `--profile-shot=bild.png`).

Im Spiel: F3 Debug an, dann F9 löst den Jumpscare aus. In den Einstellungen „Jumpscare reduziert“ bzw. „Blitze aus“ testen. Grafikstufe im Pausenmenü umschalten, das Bild ändert sich sofort.

**Steam Deck (P2-15):** `build/DERELICT_Linux/DERELICT.x86_64` auf das Deck kopieren, als Nicht-Steam-Spiel hinzufügen. Startoptionen für die Messung: `-- --bench --quality=low`. Ergebnis steht in `~/.local/share/godot/app_userdata/DERELICT/playtest/bench.csv` und in der Konsole. Ziel: jeder Raum ≥ 40 FPS. Die Messung hier im Container läuft ohne Grafikkarte (Software-Rendering, ~1 FPS) und sagt deshalb nichts; echte Werte kommen vom Deck.

**Playtest (P2-16):** Nach jedem Run fragt das Spiel Angst 1–5, Orientierung 1–5 und einen Freitext. Die Datei `runs.csv` liegt unter Windows in `%APPDATA%\Godot\app_userdata\DERELICT\playtest\`. Spalten: Datum, Seed, Ergebnis, Zeit, Todesraum, Todesort, Zeit je Fluchtschritt, Begegnungen, genutzte Items, gelesene Dokumente, Angst, Orientierung, Kommentar.

### Annahmen Phase 2

- `LightmapGI` ist noch nicht drin: die Wände entstehen zur Laufzeit aus dem Layout, ein Editor-Bake fände nichts. Sobald die Kit-Meshes fest in den Modulen stehen, kommt der Knoten dazu (siehe `assets/IMPORT_RULES.md`).
- Decals und Schrei sind Platzhalter (`placeholder_*` bzw. prozedural, `# ASSET:`).
- Das Pausenmenü pausiert das Spiel (Einzelspieler); im Koop später nicht.
- Fragebogen und Playtest-Log laufen nur auf der Slice-Karte und lassen sich überspringen.
- Der Jumpscare läuft in automatischen Tests nicht automatisch beim Tod (die Tests prüfen ihn direkt).
- Wenn ein Run vor dem ersten Schritt endet, steht die Zeit je Schritt leer im CSV.

### Speicherdateien Phase 2

- `user://settings.cfg`: zusätzlich (Art-Pass) Filmkorn, Farbsaum, Vignette, Kamera-Wackeln, Interaktions-Hervorhebung; Grafikstufe, Auflösungsskalierung, Helligkeit, alle Lautstärken, Untertitel, Textgröße, Jumpscare reduziert, Blitze aus, Blitz-Hinweis gesehen
- `user://archive.cfg`: gelesene Dokumente (über alle Runs)
- `user://playtest/runs.csv`, `user://playtest/bench.csv`

## Art-Pass AP-01 bis AP-10 (neue Art Direction)

Verbindlich: `docs/DERELICT_ArtDirection.md` (neu) und `docs/DERELICT_Spezifikation.md` (aktualisiert).
Phase 1 (Graubox-Logik, Tests) bleibt unverändert; Klassen, Signale und Autoloads bleiben, alles Neue kommt dazu.

| Aufgabe | Umsetzung |
| --- | --- |
| AP-01 Palette | `ArtPalette` (`scripts/resources/art_palette.gd`, Daten in `resources/art/palette.tres`): Signalfarben Kaltweiß, Rot, Bernstein, Gelb-Schwarz, neutral warm, Grundmaterialien, Energien. Werden als globale Shader-Parameter gesetzt (`signal_*`, `cut_cap_color`); Lampen, Status-Lampen, Leuchtflächen und Shader lesen nur von dort. Grundmaterialien als `.tres` in `resources/art/materials/`. Kit-Materialien laufen über `palette_surface.gdshader` (`PropDefinition.palette_remap`). |
| AP-02 Import und Budgets | `assets/IMPORT_RULES.md` neu, Budgets als `ArtBudgets` (`resources/art/budgets.tres`), Prüfwerkzeug `ArtCheck` (Kommandozeile `--test=art`, Editor `tools/art_check_tool.gd`), Bericht `docs/ART_CHECK.md`. Neue Ordner `art/trims/`, `art/decals/`. Kit-Texturen auf VRAM-Kompression, Mipmaps und 1024 px (Trims 2048) gesetzt: Texturspeicher des Slice von ca. 470 auf ca. 120 MB. |
| AP-03 Licht | Raumlampen (neutral warm) und Notlichter dynamisch ohne Schatten; Strom an = Grundlicht, rotes Notlicht aus (wo die Lampe heil ist); Strom aus = nur Rot. Keine Reflection Probes mehr im Slice (waren einmalig gerendert = „gebacken"). AgX, feste Belichtung, Ambient niedriger und neutral. Flackern höchstens 3 Ausfälle/s, mit „Blitze aus" nur sanftes Atmen (0,35 Hz). |
| AP-04 Taschenlampe, drei Zonen | Kaltweiß `#DCE6FF`, Kegel 32°, Schatten mit Vorrang (eigener Atlas-Quadrant). Sichtbarer Strahl: Nebel auf Mittel/Hoch, additiver Lichtkegel-Mesh auf Niedrig (`FlashlightStyle`). Sichtmaske: Zone C 12 % Helligkeit und entsättigt (statt Schwarz), 7° weicher Rand. |
| AP-05 Cutaway | Neuer Shader `ship_surface.gdshader`: schneidet auf 1,1 m statt Transparenz, dunkler Deckel `#0E0F10`, Schnitt folgt einer 0,15 s geglätteten Position. Jede geschnittene Fläche wirft keinen Schatten, eine ungeschnittene „ShadowProxy"-Kopie wirft ihn (kein Licht-Leck). |
| AP-06 Post-FX, Barrierefreiheit | `PostFx` (Korn 3 %, Vignette, chromatische Aberration bis 2,5 px am Rand, gekoppelt an den Herzschlag-Wert `ProximityAudio.pulse`, Höchstwert im Jumpscare). Neue Einstellungen (gespeichert): Filmkorn, Farbsaum, Vignette (je 0–100 %), Kamera-Wackeln Voll/Reduziert/Aus, Interaktions-Hervorhebung (Bernstein-Kontur). Kalibrierbild zeigt die Zonen A/B/C. Hauptmenü-Flackern hält sich an „Blitze aus". |
| AP-07 Qualitätsstufen | `QualityPreset` um FXAA/TAA, Schattenfilter, Nebelauflösung, Glow, Lichtkegel-Mesh, Budgets erweitert; Werte nach Tabelle 6.3/6.4. Auf dem Steam Deck (Umgebungsvariable `SteamDeck=1`) ist beim ersten Start „Niedrig" eingestellt. |
| AP-08 Räume | Neues Theme `resources/art/biotechnica_theme.tres` nur für den Slice: Wände/Böden je Sektion (Medbay-Kunststoff und Fliesen, Engineering Riffelblech, Kapseldeck Blaugrau mit Gelb-Schwarz-Sockel, Schacht Gitterrost), Schotten mit Rahmen, Gelb-Schwarz-Schwelle und zwei Bernstein-Lampen, Sektionscodes groß auf dem Boden (`MED-01`, `ENG-01`, `DECK C · 04` …), Laufstreifen in Korridoren. Kollision, Wege, Verstecke, Item- und Andockpunkte unverändert (gleiche Rechtecke). |
| AP-09 Lauscher | `ListenerFeatures`: nasses Chitin `#16130F` (Rauheit 0,2, Clearcoat), zwei durchscheinende Hörmembranen, die sich beim Lauschen aufstellen, vier Mandibeln und Membran-Kragen im Jumpscare, Licht von unten. |
| AP-10 Messung, Art-Gate | `--bench` misst zusätzlich Draw Calls und Dreiecke pro Raum gegen die Budgets der Stufe. Anleitung und Protokoll in `docs/ART_GATE.md`, Screenshot-Reihe in `docs/art_pass/`. |

Farben: Türkis (HUD, Theme, Menüs), Grün (Spind-Lampe, Pult, Sicherungen, Kapsel-Konsole, Funkgerät), Cyan (Kryo-Glas, Dokumente, Flasche, Visier) und die türkis-grünen Biotech-Adern sind auf die Palette umgestellt (Bernstein für Bedienung, gedämpftes Rot für Befall, Neutraltöne sonst).

### Art-Pass testen

```
Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=art --report=res://docs/ART_CHECK.md   # 18 Prüfungen + Budget-Bericht
Godot_v4.7.2-stable_win64.exe --path . -- --shot=bild.png --room=ROOM_POD_DECK --quality=low                              # Screenshot je Stufe
```

### Annahmen Art-Pass

- # ANNAHME: Die Graubox-Karte (Phase 1) behält ihr altes Theme und den alten Wand-Shader. Globale Dinge (Taschenlampe, Sichtmaske, Post-FX, Umgebung, HUD-Farben) gelten auch dort.
- # ANNAHME: Wände und Böden bleiben prozedural im 1-m-Raster (gleiche Kollision, gleiche Wege); das 2-m-Raster des Baukastens steckt in den Shadern (Paneele 2 m). Ein Kit aus echten Meshes (ca. 25 Teile) ist ASSET-Arbeit.
- # ANNAHME: Der Lauscher behält das 8-beinige Spinnenmodell (Test P2-17 verlangt 8 Beine, Animation bleibt); 6 Beine laut 4.1 kommen mit einem neuen Modell (ASSET). Membranen und Mandibeln sind prozedurale Platzhalter.
- # ANNAHME: Rotes Notlicht geht mit Strom nur aus, wenn der Raum eine funktionierende Lampe hat; Korridore ohne Lampe bleiben rot.
- # ANNAHME: Die Interaktions-Hervorhebung ist standardmäßig aus (Art Direction: „optional").
- # ANNAHME: Beschriftungen in der Welt sind englisch (Art Direction 2.4), z. B. `FUSES` statt `SICHERUNGEN`.
- # ANNAHME: Die Taschenlampe bekommt den größten Schatten-Quadranten; Godot vergibt Quadranten nach Bildschirmgröße des Lichts, praktisch immer die Taschenlampe.
- Noch offen (ASSET): Trim-Sheets und Decal-Atlas für `art/`, 5 Item-Modelle über dem Dreiecksbudget (siehe `docs/ART_CHECK.md`), bis zu 32 Materialien in Engineering statt 20 (Kit-Props bringen eigene Materialien mit), Lauscher-Modell mit 6 Beinen.

## Linux-Export (Steam Deck)

```
godot --headless --path . --export-release "Linux" build/DERELICT_Linux/DERELICT.x86_64
```
- Preset „Linux“, x86_64, PCK eingebettet. Die Linux-Exportvorlage 4.7.2 muss installiert sein.

## Steuerung

| Aktion | Maus/Tastatur | Controller |
|---|---|---|
| Bewegen | WASD | Linker Stick |
| Zielen / Lampe ausrichten | Maus | Rechter Stick |
| Schleichen | Strg (halten) | L3 (umschalten) |
| Sprinten | Shift | LB |
| Interagieren (Tür, Spind, Aufheben) | E | A |
| Item benutzen | Linksklick | RT |
| Item werfen | Rechtsklick | LT |
| Taschenlampe | F | Y |
| Slots | 1–4 / Mausrad | Steuerkreuz |
| Item ablegen | G | X |
| Debug-Ansicht | F3 | Back |
| Jumpscare testen (nur mit F3 an) | F9 | – |
| Vollbild an/aus | F11 | – |
| Pausenmenü | Esc | Menü |

Start-Inventar: Radio (Slot 1) und 2 Glasflaschen (Slot 2). Weitere Flaschen liegen im Level.
**Radio:** Linksklick legt es ab, nochmal Linksklick löst es aus der Ferne aus (8 s Lärm). Mit E wieder aufheben.

## Neu in Runde 3 (Anpassung an die Projektregeln)

- Ordnerstruktur nach Vorgabe: `scenes/` nach Feature, `scripts/` nur für Skripte ohne eigene Szene, `assets/`, `resources/`, `addons/`. Skripte liegen neben ihrer Szene.
- Spieldaten als Resources: Level-Layout (`resources/levels/graybox_layout.tres`), Alien-Werte (`resources/aliens/listener.tres`), Items (`resources/items/`), Startausrüstung als Export an `Main`.
- „Call down, signal up“: kein `get_parent()` mehr. Alien meldet `player_caught`, Spieler meldet `object_spawned`; `Main` verdrahtet beides.
- Keine Magic Numbers mehr (Konstanten oder `@export`), Skriptreihenfolge nach Styleguide, alle Kommentare auf Deutsch.
- HUD, Todesbildschirm, Debug-Overlay, Sichtkegel und Stimulus-Kreise sind jetzt echte Szenen statt Code-Aufbau; Inline-Shader liegen in `assets/shaders/`.
- Raycasts des Sichtkegels laufen in `_physics_process`, Stimulus-Kreise kommen aus einem Objektpool, das Debug-Overlay baut seinen Text nur 10× pro Sekunde.
- **Einstellungen** im Hauptmenü: Gesamt- und Effektlautstärke (Audio-Busse `Master`/`SFX`), Vollbild (auch F11). Gespeichert in `user://settings.cfg`.
- **Statistik** im Hauptmenü: Anzahl Runs und längstes Überleben, gespeichert in `user://stats.cfg` (Permadeath, keine Spielstände).

## Fix: Spind-Suche (Runde 3b)

Vorher hat Search immer zuerst den Spind geprüft, der der letzten Spur am nächsten war. Weil die letzte Spur fast immer dein eigener Weg zum Spind war, wurde praktisch immer dein Spind geöffnet. Jetzt gilt:
- **Gezielt geöffnet** wird ein Spind nur, wenn das Alien die Spindtür gehört hat (Wahrscheinlichkeit 75 %). Normales Einsteigen (0,12) hört der Lauscher bis ca. 6 m, **schleichend einsteigen** (Strg halten, 0,04) nur bis ca. 2,6 m.
- **Ohne Hinweis** wählt es zufällig unter den Verstecken im Umkreis von 10 m und öffnet höchstens 2 davon pro Suche.

## Neu in Runde 4: Sci-Fi-Optik für die Map

Die Map ist dieselbe wie vorher (Layout, Türen, Spinde, Schacht, Navmesh, Schall-Wände). Nur die Optik kommt jetzt aus einem **LevelTheme** (`resources/levels/scifi/scifi_theme.tres`):
- Böden (Räume, Korridore, Schacht) und Wände mit Texturen aus dem Sci-Fi Starter Kit. Der Wand-Cutaway funktioniert weiter (Shader `wall_cutaway.gdshader` projiziert die Kit-Texturen auf die Wandblöcke).
- Türen und Spinde bekommen ihr Material vom Level (`panel_material` / `body_material`, call down).
- Kisten, Notlampen, Konsolen, Betten, Rohre, Schränke und Bodenschriften (LAB, TECH, ZONE, WARNING ...) aus dem Kit, eingepasst mit `PropFitter` (skaliert jedes Prefab auf eine Zielgröße in Metern).
- Wanddeko steht nur an den Nordwänden (die werden vom Cutaway nie weggeschnitten) und ist höchstens 0,35 m tief, also kleiner als der Alien-Radius: das Navmesh ändert sich nicht.
- Blutflecken und Schleifspuren aus Free Blood VFX, verteilt mit eigenem Zufall aus dem Run-Seed (verbraucht `RunState.rng` nicht).
- Ohne Theme (`theme` leer) baut das Level wieder die alte Graubox.

### Asset-Lizenzen

| Asset | Autor | Lizenz (Kurzfassung) |
|---|---|---|
| Sci-Fi Starter Kit | Creepy Cat | Nutzung in eigenen Spielen (auch kommerziell) und Ändern erlaubt. Nennung von Creepy Cat in den Credits. Nicht als Asset weitergeben/verkaufen, nicht in öffentliche Repos oder Marktplätze hochladen, kein NFT/KI-Training. |
| Free Blood VFX | Vefects | Kostenlos und lizenzgebührenfrei in kommerziellen und nicht-kommerziellen Projekten. Weitergabe nur als Teil des fertigen Spiels. Nicht weiterverkaufen, nicht in öffentliche Repos oder Stores hochladen, nicht als eigenes Werk ausgeben. |

Folgen fürs Projekt:
- In die Credits gehört: „Sci-Fi Starter Kit by Creepy Cat“ und „Free Blood VFX by Vefects“.
- Wird das Projekt in ein **öffentliches** Git-Repo gestellt, müssen `assets/Sci-Fi_Starter_Kit/` und `assets/Vefects/` draußen bleiben (stehen in `.gitignore`). In der exportierten .exe sind sie erlaubt.

### Kit-Anpassungen

Die Kit-Dateien verwiesen intern auf `res://Creepy_Cat/...` und `res://Vefects/...`. In den verwendeten Dateien sind die Pfade auf `res://assets/...` umgestellt. In den Kit-Materialien wurde `emission_intensity` entfernt (gibt Fehler, wenn „Physical Light Units“ aus ist). Nicht verwendete Kit-Dateien mit alten Pfaden können im Editor Abhängigkeitsfehler melden, das betrifft das Spiel nicht.

## Neu in Runde 5: Sounds und erkennbare Spinde

- Sounds aus dem Ordner `sounds/` liegen jetzt in `assets/audio/` (Projektstruktur): `ambient.mp3`, `breathing.mp3`, `heartbeat.mp3`, `mainmenu.mp3`. Alle vier sind als Loop importiert.
- **Menümusik** (`mainmenu.mp3`, -3 dB) läuft im Hauptmenü, **Ambience** (`ambient.mp3`, -21 dB, bewusst leise) im Spiel. Beide laufen über den neuen Bus **Music**; in den Einstellungen gibt es dafür den Regler „Musik & Atmosphäre“ (Standard 70 %).
- **Atmen und Herzschlag** hört man nur im Spind: Sie werden beim Einsteigen eingeblendet (1,2 s) und beim Aussteigen oder Entdecktwerden ausgeblendet (0,6 s). Die Atem-Aufnahme ist sehr leise und wird um +19 dB angehoben, der Herzschlag läuft mit -14 dB. Das alte synthetische Atemgeräusch ist entfernt; das Atem-Signal für das Alien (0,02) bleibt unverändert.
- **Spinde** sind jetzt petrolfarben lackiert (ohne Wandtextur), haben oben einen grün leuchtenden Statusstreifen und einen orange leuchtenden Griff. Wanddeko wird nicht mehr direkt neben Spinde gestellt.

## Neu in Runde 6: ruhigere Optik und Horror-Licht

- **Wände** nutzen keine Kit-Atlas-Texturen mehr, sondern ruhige, prozedurale Platten im Shader `wall_cutaway.gdshader` (`use_panels`): 2 m × 1,3 m Platten mit feinen Fugen, leichte Helligkeitsabweichung je Platte (gegen Wiederholung), dunkler Sockel, schmale ockerfarbene Akzentlinie, großflächiger Schmutz aus `resources/levels/scifi/grime_noise.tres`.
- **Böden** nutzen den neuen Shader `assets/shaders/floor_plates.gdshader`: große Metallplatten (Räume 2 m, Korridore 1,5 m, Schacht 0,5 m), Schmutz und vereinzelte feuchte, glänzende Stellen.
- **Ambience** ist jetzt `assets/audio/ambient_loop.ogg`: aus `ambient.mp3` geschnitten (Ein-/Ausblendung entfernt) und mit 0,5 s Überblendung nahtlos gemacht. OGG loopt in Godot ohne Lücke (MP3 hat Encoder-Pausen).
- **Licht:**
  - Umgebungslicht deutlich dunkler (0,35 statt 0,9).
  - Jeder Raum hat eine kalte Neonröhre unter der Decke. Pro Run (aus dem Seed) ist sie an, flackert wie eine defekte Röhre (meist an, dann kurze Aussetzer-Serien) oder ist ganz ausgefallen (25 %). Die Kryo-Bucht (Start) ist nie dunkel.
  - Korridore haben nur die roten Notlichter.
  - **Licht unter Türen:** Liegt hinter einer Tür ein beleuchteter Raum, leuchtet auf der Korridorseite ein Lichtspalt am Türboden und ein schwacher Lichtschein fällt auf den Korridorboden. Beides flackert synchron mit der Röhre im Raum. So sieht man vom Korridor aus, wo Licht brennt.
  - Einstellbar im Inspector von GrayboxLevel unter „Room lights“.

## Neu in Runde 7: Monster fängt zuverlässig, Flucht ist möglich

- **Fehler „Monster steht am Spieler und tötet nicht“:** Der Fang wurde nur im Zustand HUNT geprüft. Lief das Alien in PATROL, INVESTIGATE oder SEARCH (es sieht nach hinten nichts) in den Spieler hinein, passierte nichts. Jetzt tötet eine Berührung in jedem Zustand außer RETREAT. Reichweite: in HUNT `catch_distance`, sonst `touch_catch_distance` (0,9 m).
- **Jagdtempo** (alles in `resources/aliens/listener.tres`, im Inspector einstellbar):
  - `hunt_speed` 5,8 m/s (vorher 6,0). Sprint ist 5,5 m/s, das Alien bleibt also schneller.
  - `acceleration` 2,5 m/s²: Das Alien läuft mit Patrouillentempo an und braucht gut 1,5 s bis zum Jagdtempo. Ein früher Sprint verschafft Vorsprung.
  - `door_open_pause` 0,5 s: Beim Öffnen einer Tür bleibt es kurz stehen und muss neu anlaufen. Türen zwischen dir und dem Alien kosten es also Zeit.
- Neue Tests: „Berührung im Zustand Search tötet“, „Alien beschleunigt“ (nach 0,5 s langsamer als Sprint, nach 2,5 s schneller), Jagdtempo höchstens 10 % über Sprint. Der Radio-Test und der Neustart-Test wurden stabiler gemacht (47 Prüfungen).

## Neu in Runde 8: Fang beim Weglaufen, feineres Gehör

- **Fehler „Fang beim Weglaufen greift nicht“** (war nicht die Hitbox, sondern die KI):
  - Öffnete das Alien selbst eine Tür, hörte es deren Geräusch, hielt es für ein fremdes Geräusch und wechselte mitten in der Jagd zu INVESTIGATE (langsamer, kleinere Fangweite). Jetzt ist die Quelle des Türgeräuschs der, der die Tür bewegt: Das Alien überhört seine eigenen Türen. Öffnet der Spieler auf der Flucht eine Tür, gilt das für ein jagendes Alien als Spur des Spielers statt als Ablenkung.
  - In der Jagd lief das Alien nur zur letzten Schrittposition, die immer etwas hinter dem Spieler liegt. Stand der Spieler (oder steckte an einer Tür fest), blieb es ca. 1,6 m vor ihm stehen und gab auf. Neu ist ein **Nahsinn** (`close_sense_distance` 3 m): Im Umkreis läuft das jagende Alien direkt auf den Spieler zu. Im Spind wirkt der Nahsinn nicht.
- **Gehör** (`resources/aliens/listener.tres`):
  - `hearing_sensitivity` 1,3 (vorher 1,0), `hearing_radius` 20 m (vorher 18 m).
  - Hörweiten ohne Wand: Schleichen ~4 m, Gehen ~10 m, Sprinten ~17,8 m (vorher 3 / 9 / 15,5 m).
  - `investigate_duration` 13 s (vorher 10 s): Es sucht an einer Geräuschquelle länger.
- Tests: Die Hörweiten-Tests rechnen die Erwartung jetzt aus listener.tres aus. Neu: „Alien erreicht den stehenden Spieler hinter der letzten Spur“ und „eigene Tür lenkt nicht ab“ (49 Prüfungen).

## Level

6 Räume (Kryo-Bucht = Start, Labor, Lager, Technik, Quartiere, Frachtraum), 2 Korridore (Nord/Süd) als Rundweg,
ein Wartungsschacht zwischen den Korridoren (nur für den Spieler), Schiebetüren, 10 Spinde, rote Notlichter.

## Prüfkriterien selbst testen

**Im Spiel (F3 an):**
- P1-02: Mit Strg/ohne/Shift laufen, Tempo und Ausdauer stehen im Overlay. Sprint endet bei Ausdauer 0.
- P1-03: In jeden Raum gehen, Wände auf der Kameraseite werden zu Stummeln und um den Spieler ausgeschnitten.
- P1-04: Die leuchtend blaue Kugel in der Kryo-Bucht verschwindet, wenn du dich wegdrehst oder eine Wand dazwischen ist.
- P1-05/06: Debug-Kreise zeigen jedes Geräusch (rot = Spieler, blau = Umgebung), das Overlay zeigt den beim Alien
  ankommenden Wert und die Zahl der Wände dazwischen.
- P1-07/08: Das Label über dem Alien zeigt den Zustand (PATROL, INVESTIGATE, HUNT, SEARCH).
- P1-09: Radio im Technikraum ablegen, weggehen, auslösen: der Lauscher läuft hin. Im Spind findet er dich nur, wenn er ihn öffnet.
- P1-10: Fangen lassen, E drücken, neuer Run mit neuem Seed.

**Automatisch (Kommandozeile, im Projektordner):**
```
Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=all       # 49 Prüfungen P1-01 bis P1-10
Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=restart   # 12x Tod + Neustart, Speicherverlauf
Godot_v4.7.2-stable_win64.exe --path . -- --seed=1234 --debug                                  # fester Seed, Debug an
Godot_v4.7.2-stable_win64.exe --path . -- --shot=bild.png --pose=corridor                      # Screenshot (start/corridor/alien/debug/locker/shaft/death)
```

## Annahmen (`# ANNAHME` im Code)

- Geräusch-Abfall: `Stärke / (1 + (d / 2,73)²)`, Hörschwelle des Lauschers 0,021, Empfindlichkeit 1,3. Ergibt: Schleichen ~4 m, Gehen ~10 m, Sprinten ~17,8 m. Jede Wand halbiert.
- Nach leerer Ausdauer ist Sprint erst ab 25 wieder möglich.
- Spindtür öffnen/schließen macht ein leises Geräusch (0,12).
- Lautes fremdes Geräusch (Radio, Flasche) holt den Lauscher aus der Jagd (Investigate).
- Radio ist nicht werfbar.
- Ein schwaches „Restlicht“ um den Spieler (3–4 m), damit die direkte Umgebung ohne Lampe erkennbar bleibt.
- Ausdauer/Batterie als kleine Balken im Prototyp (später über Bildschirmränder/Atmung).
- Das Level ist eine handgebaute Textkarte in `resources/levels/graybox_layout.tres` (LevelLayout-Resource) (1 Zeichen = 1 m) und wird beim Laden zu Geometrie, Navmesh wird zur Laufzeit gebacken.
- Der Schacht ist durch Seitenplatten 0,76 m breit: der Spieler (Radius 0,3) passt durch, Alien (0,5) und Navmesh nicht.
- Retreat ist laut Spec vorerst leer und geht sofort zurück zu Patrol.
- Director ist ein leerer Autoload (kommt in Phase 2).

## Projektaufbau

```
res://
  scenes/
    main/          main.tscn (Spielszene)
    player/        player, camera_rig, vision_cone (+ inventory.gd)
    enemies/alien/ alien.tscn, Zustandsautomat, states/ (Patrol, Investigate, Hunt, Search, Retreat)
    interactables/ door, hiding_spot, item_pickup
    items/         world_radio, thrown_bottle
    levels/        graybox_level
    ui/            main_menu, hud, death_screen
    debug/         debug_overlay, stimulus_debug_drawer
  scripts/
    autoloads/     RunState, StimulusBus, Director, GameSettings
    resources/     AlienData, ItemData, LevelLayout, LevelTheme, PropDefinition, EscapeStep, EscapeRoute, LoreDocument
    core/          Stimulus, Sfx (synthetische Platzhalter-Sounds), GrayboxMaterials
    items/         ItemLogic, RadioLogic, BottleLogic, InventorySlot
    interactables/ Interactable (Basisklasse)
    levels/        FlickerLight, PropFitter (passt Kit-Prefabs auf Zielgröße ein)
    debug/         test_runner.gd
  assets/          Sci-Fi_Starter_Kit/ (Creepy Cat), Vefects/ (Blut), shaders/, localization/text.csv (de/en über tr()), audio/, fonts/
  resources/       aliens/, items/, levels/ (scifi/: Theme + Materialien), audio/default_bus_layout.tres
  addons/
```

### Szenenbäume

**scenes/main/main.tscn**
- Main: Node3D (`main.gd`; start_items = [radio, bottle], start_counts = [1, 2])
  - WorldEnvironment: WorldEnvironment (Hintergrund schwarz, Ambient 0,9, ACES, Glow an)
  - GrayboxLevel: Instanz `graybox_level.tscn`
  - Player: Instanz `player.tscn`
  - Alien: Instanz `alien.tscn`
  - CameraRig: Instanz `camera_rig.tscn`
  - VisionCone: Instanz `vision_cone.tscn`
  - StimulusDebugDrawer: Instanz `stimulus_debug_drawer.tscn`
  - Hud: Instanz `hud.tscn`
  - DeathScreen: Instanz `death_screen.tscn`
  - DebugOverlay: Instanz `debug_overlay.tscn`

**scenes/levels/graybox_level.tscn**
- GrayboxLevel: Node3D (`graybox_level.gd`; layout = graybox_layout.tres, theme = scifi_theme.tres, bottle_data = bottle.tres)
  - NavigationRegion3D: NavigationRegion3D (Wände, Böden, Kisten-/Deko-Kollision und Spinde werden zur Laufzeit hier erzeugt und gebacken)
  - (zur Laufzeit) Kit-Props, Bodenschriften, Blut-Decals, Notlichter mit Kit-Lampe, RoomLight_<Raum> (OmniLight3D/FlickerLight + Röhre), DoorLeak-Lichter und DoorGap-Leuchtspalte an den Türen

**scenes/player/vision_cone.tscn**
- VisionCone: Node (`vision_cone.gd`)
  - MaskViewport: SubViewport (Maske in halber Auflösung)
    - Background: ColorRect (schwarz)
    - Holder: Node2D
      - FloorPolygon: Polygon2D (Umriss auf Bodenhöhe)
      - TopPolygon: Polygon2D (Umriss auf 2 m Höhe)
  - OverlayLayer: CanvasLayer (layer 1)
    - Overlay: ColorRect (ShaderMaterial `vision_mask.gdshader`)

**scenes/ui/hud.tscn**
- Hud: CanvasLayer (layer 5, `hud.gd`)
  - Root: Control (Full Rect, Maus ignorieren)
    - LockerView: Control (%LockerView, unsichtbar)
      - Slits: ColorRect (ShaderMaterial `locker_slits.gdshader`)
      - HidingHint: Label
    - Bars: VBoxContainer (unten links)
      - StaminaRow: HBoxContainer → Caption: Label, StaminaBar: ProgressBar (%)
      - BatteryRow: HBoxContainer → Caption: Label, BatteryBar: ProgressBar (%)
      - SneakLabel: Label (%)
    - SlotRow: HBoxContainer (%; unten Mitte) → Slot1–Slot4: PanelContainer → Label
    - Prompt: Label (%)
    - Hint: Label (%)

**scenes/ui/main_menu.tscn**
- MainMenu: Control (Full Rect, `main_menu.gd`)
  - Background: ColorRect
  - Glow: ColorRect (%; ShaderMaterial `menu_glow.gdshader`)
  - Center: CenterContainer
    - Column: VBoxContainer
      - Title, Subtitle, Lore: Label; Spacer: Control
      - MainBox: VBoxContainer (%) → NewRunButton, SeedRow (SeedEdit: LineEdit, SeedButton), SettingsButton, ControlsButton, QuitButton: Button; StatsLabel: Label
      - SettingsBox: VBoxContainer (%, unsichtbar) → MasterRow/SfxRow (Caption: Label, Slider: HSlider 0–1 Schritt 0,05, Value: Label), FullscreenCheck: CheckButton, SettingsBack: Button
      - ControlsBox: VBoxContainer (%, unsichtbar) → ControlsText: Label, ControlsBack: Button

**scenes/ui/death_screen.tscn**
- DeathScreen: CanvasLayer (layer 20, process_mode Always, `death_screen.gd`)
  - Background: ColorRect (schwarz) → Box: VBoxContainer → Title: Label (%), Info: Label (%)

**scenes/debug/debug_overlay.tscn**
- DebugOverlay: CanvasLayer (layer 15, process_mode Always) → Panel: PanelContainer (%) → Text: Label (%)

Player, Alien, Kamera-Rig, Türen, Spinde und Items sind unverändert aus Runde 2 (nur verschoben).

### Projekteinstellungen

- Autoloads: RunState, StimulusBus, Director, GameSettings (`scripts/autoloads/`)
- Physik-Ebenen: 1 World, 2 Player, 3 Alien, 4 Interactable, 5 SoundOcclusion
- Audio: `audio/buses/default_bus_layout = res://resources/audio/default_bus_layout.tres` (Bus `SFX` → `Master`)
- Input Map: alle Aktionen inkl. `toggle_fullscreen` (F11) und `toggle_debug` (F3)
- Shader-Globals: `player_position` (vec3), `cutaway_strength` (float)
- Übersetzungen: `assets/localization/text.de.translation`, `text.en.translation` (aus `text.csv` importiert)

### Speicherdateien

- `user://settings.cfg`: Lautstärken (Gesamt, Effekte, Musik), Vollbild
- `user://stats.cfg`: Runs gesamt, längstes Überleben (Test- und Screenshot-Läufe speichern nichts)
- Unter Windows liegt `user://` in `%APPDATA%\Godot\app_userdata\DERELICT\`.

## Windows-Export

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" build/DERELICT/DERELICT.exe
```
- Preset „Windows Desktop“, PCK eingebettet (eine einzelne .exe).
- Ausschlussfilter: `tools/*`, die Quaternius-Rohpakete und alle **ungenutzten** Dateien aus `assets/Sci-Fi_Starter_Kit/`, `assets/Vefects/`, `assets/models/`, `assets/materials/` (bleiben im Projekt). Die Liste erzeugt `godot --headless --path . --script res://tools/export_usage.gd` über die Abhängigkeiten aller Spiel-Szenen/-Resources (Ergebnis `tools/export_exclude.txt`, Übersicht `docs/EXPORT_USAGE.md`). **Wenn ein neues Kit-Teil benutzt wird: Skript neu laufen lassen und den Inhalt von `export_exclude.txt` hinter die festen Einträge in `exclude_filter` (beide Presets) setzen**, sonst fehlt das Teil in der EXE. Danach die exportierte EXE mit `--test=p2` prüfen.
- Exportvorlagen 4.7.2 müssen installiert sein (Editor → Editor → Exportvorlagen verwalten).
- `.csv` wird beim Export automatisch zu `.translation`; die Übersetzungen müssen daher nicht extra eingeschlossen werden.
- Sounds sind zur Laufzeit synthetisiert, Schrift ist die Godot-Standardschrift.
- Grafik-Assets: Sci-Fi Starter Kit (Creepy Cat) und Free Blood VFX (Vefects), Lizenzen siehe oben. Ungenutzte Kit-Dateien schließt der Ausschlussfilter aus (siehe oben).

## Demo-Ausbau (2026-12-11)

- **Level-Optik:** `SliceLevel.dressing` (`resources/levels/slice_dressing.tres`, Klasse `LevelDressing`) steuert `SliceDressing`: Kit-Wandmodule je Raum-/Sektionsstil (`wall_modules`, Länge 4 m, Überstand `module_protrusion`), Möbel je Raum (`edge_props`, PropDefinitions mit `collision_size`) und Bodenkram (`floor_clutter`). Leeres `dressing` = alter Stand. Neue Kit-Teile: danach `tools/export_usage.gd` laufen lassen (siehe Windows-Export).
- **Sounds:** Rohdateien (CC0) → Rezept-JSON → `tools/audio_render.gd` (Aufnahme im Movie-Maker-Modus, dann `--split`) → `assets/audio/sfx/*.wav`. Neue Varianten in `Sfx.BANK` eintragen; fehlende Dateien fallen auf die synthetischen Klänge zurück.
- **Tests:** `--test=p2` enthält 6 DEMO-Prüfungen (Ausbau gebaut, Spawnpunkte frei, alle Bank-Klänge aus Aufnahmen, Spieler-Wurf/Rucksack, Lauscher-Jagdschrei).
