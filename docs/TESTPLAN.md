# DERELICT – Testplan

Ziel: Nicht jede Änderung braucht alle Tests. Meist reichen der **Unit-Test der geänderten Stelle** und die **Tests der Systeme, die über Ecken davon abhängen**. Der volle Lauf ist für Release/EXE-Export und für kritische Änderungen da.

Einzige Quelle für Systeme, Abhängigkeiten, Datei-Zuordnung und Test-Tags: `scripts/debug/test_catalog.gd` (`TestCatalog`). Die Matrix unten wird daraus erzeugt.

## 1. Regeln

| Stufe | Wann | Aufruf |
|---|---|---|
| **Unit** | Während der Arbeit, nach jeder kleinen Änderung an einem System | `--test=unit:<system>` (kurz `--test=<system>`) |
| **Betroffen** (Standard zum Abschluss einer Änderung) | Jede Änderung, bevor der Thread „fertig“ meldet | `tools/run_tests.ps1 -Run` bzw. `--test=impact:<system>` |
| **Voll** | (a) vor jedem EXE-Export/Release, (b) kritisches System geändert (`core`, `level_graybox`: `main.gd`, `run_state.gd`, `project.godot`, `graybox_level.gd`), (c) Datei ohne Regel im Katalog und unklar, was sie berührt, (d) ein Betroffen-Lauf schlägt an unerwarteter Stelle fehl | `tools/run_tests.ps1 -Full` (= `all`, `p2`, `art`, `restart`, `menu`) |

Weitere Regeln:
- **Runner geändert** (`test_runner*.gd`): nur dessen Suite komplett (macht das Werkzeug automatisch). `test_catalog.gd` geändert: p1, p2, art.
- **Viel betroffen**: Trifft die Auswahl ≥ 75 % einer Suite, läuft die Suite gleich komplett (automatisch).
- **Langlauf** `--test=stuck --seed=N [--sim=600]` nur bei Änderungen an Bewegung/Pfad des Lauschers oder am Navmesh-Bake, von Hand.
- **Neue Prüfung**: in die Testfunktion des Systems (`check(...)`), neue Funktion nur für ein neues System. Neue Funktion → Eintrag in `TestCatalog.TESTS` (Suite, Funktion, direkt geprüfte Systeme) und Aufruf mit `if _want(...)` im Runner.
- **Jeder Test läuft auch einzeln**: Vorbedingungen (KI an/aus, Items im Inventar, Spieler lebt) setzt der Test selbst, er verlässt sich nicht auf den Test davor. Prüfen mit `--test=<test-id>`.
- **Neue Datei/neues System**: Regel in `TestCatalog.FILE_RULES`, ggf. `SYSTEMS`/`DEPENDENTS` ergänzen, dann Matrix neu erzeugen (Abschnitt 5).
- Im INFO.md-Eintrag unter „Tests“ nennen, welche Stufe lief (z. B. „impact:items: p1 26/26, p2 56/56“).

Zum Maßstab: Der volle Lauf dauert hier ca. 30 s (all 10 s, p2 12 s, art 3 s, restart 3 s, menu 2 s). Der Gewinn der Auswahl ist weniger Rechenzeit als Fokus: weniger Ausgabe, keine Fehlalarme aus fremden Systemen (z. B. der statistisch wackelige Search-Zufallstest), und jede Änderung wird bewusst eingeordnet.

## 2. Betroffenheitsanalyse (Checkliste vor und nach jeder Änderung)

1. **Was ändere ich?** Dateien auflisten. `tools/run_tests.ps1 -Files <dateien>` zeigt Systeme, abhängige Systeme und Tests.
2. **Direkte Systeme** prüfen: Stimmt die Zuordnung? (Bei `?`-Dateien von Hand einordnen und Regel ergänzen.)
3. **Über Ecken**: Matrix lesen. Zusätzlich selbst fragen:
   - Ändert sich ein **Signal**, eine öffentliche Methode oder ein `@export`-Name? → alle Nutzer suchen (`grep`), deren Systeme dazunehmen.
   - Ändert sich ein **Geräusch-Reiz** (Stärke, Label) → `stimulus` + `alien_ai`.
   - Ändert sich **Kollision/Physik-Ebene** oder Geometrie im Level → `navigation` (Bake), `vision`, `stimulus` (Wanddämpfung).
   - Ändert sich eine **Resource-Klasse** (`scripts/resources/`) → alle Systeme mit `.tres` dieser Klasse.
   - Ändert sich ein **Autoload** → alle Aufrufer; `RunState`/`Main` = kritisch.
   - Nur **Optik** (Material, Mesh, Shader) → `art`-Suite für das System, Gameplay-Tests nur bei geänderter Kollision.
4. **Unit-Test** der direkten Systeme laufen lassen, Fehler beheben.
5. **Betroffen-Lauf**: `tools/run_tests.ps1 -Run` (bzw. `-Files … -Run`, wenn im Arbeitsbaum fremde Änderungen liegen; mit `-Depth 2` eine Ecke weiter).
6. **Voll** nur nach den Regeln oben (vor allem vor EXE-Export).
7. Ergebnis + Stufe in INFO.md eintragen.

## 3. Aufrufe

Alle Aufrufe mit `Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- <argumente>`:

| Argument | Wirkung |
|---|---|
| `--test=all` / `p2` / `art` / `restart` / `menu` / `stuck` | volle Suite wie bisher (unverändert) |
| `--test=unit:items,doors` oder `--test=items` | Tests, die diese Systeme direkt prüfen |
| `--test=impact:items` | dazu die Tests der direkt abhängigen Systeme |
| `--test=p2.items,p1.radio` | einzelne Tests per ID |
| `--suite=p1\|p2\|art` | welche Suite der Prozess übernimmt (eine Karte pro Prozess: p1 = Graubox, p2/art = Slice). Ohne Angabe: erste Suite mit Treffern; die anderen nennt die Ausgabe als fertigen Aufruf. |

PowerShell-Werkzeug `tools/run_tests.ps1` (ruft `tools/test_impact.gd` auf und startet je Suite einen Prozess):

```powershell
.\tools\run_tests.ps1                                  # Vorschlag aus git diff + neuen Dateien
.\tools\run_tests.ps1 -Files scenes/items/thrown_bottle.gd -Run
.\tools\run_tests.ps1 -Select impact:hiding -Run
.\tools\run_tests.ps1 -Full                            # vor EXE-Export
```

Achtung: Ohne `-Files` nimmt das Werkzeug alle uncommitteten Änderungen (derzeit ist fast nichts committet, also meist „voll“). Threads geben darum ihre eigenen Dateien mit `-Files` an.

## 4. Suiten und Test-IDs

| Suite | Runner | Karte | Test-IDs |
|---|---|---|---|
| p1 | `scripts/debug/test_runner.gd` | Graubox | p1.seed, p1.movement, p1.vision, p1.door_walk, p1.navigation, p1.stimulus, p1.listener, p1.radio, p1.bottle, p1.locker, p1.catch |
| p2 | `scripts/debug/test_runner_p2.gd` | Slice | p2.layout, p2.seed_distribution, p2.reachability, p2.machine_noise, p2.footsteps, p2.items, p2.documents, p2.escape_and_power, p2.director, p2.settings_and_menus, p2.credits, p2.jumpscare, p2.procedural_rig, p2.alien_unstuck, p2.demo_pass, p2.back_to_menu (immer zuletzt) |
| art | `scripts/debug/test_runner_art.gd` | Slice | art.art_check, art.palette, art.flashlight, art.quality, art.flicker, art.post_fx, art.power_lights, art.shadow_proxies, art.colors, art.room_materials, art.listener, art.highlight |
| restart | `test_runner.gd` (`--test=restart`) | Graubox | restart.memory (nur als Ganzes) |
| menu | `test_runner_p2.gd` (`--test=menu`) | Slice | menu.back_to_menu (nur als Ganzes) |
| p3a | `scripts/debug/test_runner_p3a.gd` | Test-Schiff (`--map=ship_test`) | p3a.generator_determinism, p3a.generator_seeds, p3a.distribution_seeds, p3a.deck_layout, p3a.deck_reachability, p3a.alien_stairs, p3a.player_connectors, p3a.deck_sound, p3a.door_types, p3a.power_v2, p3a.life_support_seal, p3a.health_hazards, p3a.body_feedback, p3a.hiding_kinds, p3a.module_variants, p3a.sections_p311. `--seeds=N` setzt die Seed-Zahl der Generator-/Verteilungs-Prüfungen (Standard klein, Gate 1.000). |
| ship | `test_runner_p3a.gd` (`--test=ship --map=ship --seed=N`) | generiertes Schiff | ship.generated (nur als Ganzes, ein Seed pro Prozess; enthält Schiffsplan-Terminal P3-12). `--pod-bot`: nur der Rettungskapsel-Bot (P3-12). `--bench-variants` (ohne `--headless`): Draw Calls/Dreiecke je Varianten-Raum. |

**Gate 3a (Phase 3a, voller Lauf):** `.\tools\run_tests.ps1 -Full` plus

```powershell
D:\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=p3a --seeds=1000
foreach ($s in 42,1,2,3,777,31337,1234,5,9,100,200,300) { D:\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=ship --map=ship --seed=$s }
foreach ($s in 1..20) { D:\Godot\Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . -- --test=ship --map=ship --seed=($s * 37 + 3) --pod-bot }
```

Die 20 Bot-Seeds sind fest (`37·i + 3`, i = 1…20). Modul-Varianten nach Änderungen an `tools/module_variants.gd` neu bauen: `git checkout -- scenes/levels/modules/engineering.tscn scenes/levels/modules/pod_deck.tscn`, dann `--headless --path . res://tools/module_variants.tscn`.

## 5. Betroffenheitsmatrix

Erzeugt mit `godot --headless --path . --script res://tools/test_impact.gd -- --matrix`. „Direkt abhängig“ = Systeme, die bei einer Änderung am System über Ecken betroffen sein können. „Zusätzlich bei impact“ = Tests dieser Systeme.

| System | Inhalt | Direkt abhängig (über Ecken) | Unit-Tests | Zusätzlich bei impact |
|---|---|---|---|---|
| `core` | RunState/Seed, Main, project.godot (Input Map, Physik-Ebenen, Autoload-Liste) | **kritisch: volle Suiten p1, p2, restart** | p1.seed, p2.seed_distribution, restart.memory | - |
| `player_move` | Spielerbewegung, Gangarten, Ausdauer (player.gd) | footsteps, stimulus, hiding, camera, player_avatar | p1.movement, p1.stimulus, p2.footsteps, p3a.player_connectors, p3a.health_hazards, p3a.body_feedback, p3a.sections_p311 | p1.listener, p1.bottle, p1.locker, p2.machine_noise, p2.demo_pass, p3a.deck_sound, p3a.hiding_kinds, p3a.module_variants |
| `player_avatar` | Spielerfigur: Modell, Retargeting, Animationen | - | p2.demo_pass | - |
| `camera` | Kamera-Rig inkl. Spind-Ansicht | hiding, jumpscare | p1.locker | p2.jumpscare, p3a.hiding_kinds, p3a.module_variants |
| `vision` | Sichtkegel und Sichtmaske | flashlight, hiding, cutaway | p1.vision, p1.door_walk, p3a.sections_p311 | p1.locker, p2.items, art.flashlight, art.shadow_proxies, p3a.hiding_kinds, p3a.module_variants |
| `flashlight` | Taschenlampe, Batterie | vision, items, art_palette | p1.vision, p2.items, art.flashlight | p1.door_walk, p1.radio, p1.bottle, p2.seed_distribution, art.palette, art.colors, p3a.distribution_seeds, p3a.door_types, p3a.health_hazards, p3a.sections_p311 |
| `stimulus` | StimulusBus, Geräusch-Reize, Wanddämpfung | alien_ai, footsteps, items, hiding, escape | p1.stimulus, p1.listener, p1.bottle, p2.machine_noise, p2.footsteps, p3a.deck_sound | p1.radio, p1.locker, p1.catch, p2.seed_distribution, p2.items, p2.escape_and_power, p2.director, p2.alien_unstuck, p2.demo_pass, p3a.distribution_seeds, p3a.alien_stairs, p3a.door_types, p3a.health_hazards, p3a.hiding_kinds, p3a.module_variants |
| `footsteps` | Schrittgeräusche je Untergrund, Schritt-Takt | alien_ai | p2.footsteps | p1.listener, p1.radio, p1.locker, p1.catch, p2.director, p2.alien_unstuck, p2.demo_pass, p3a.alien_stairs, p3a.deck_sound, p3a.door_types, p3a.hiding_kinds |
| `alien_ai` | Lauscher-KI: State Machine, Hören, Jagd, Stuck-Erkennung, Stimme | director, hiding, run_end, alien_rig, jumpscare, navigation | p1.listener, p1.radio, p1.locker, p1.catch, p2.director, p2.alien_unstuck, p2.demo_pass, p3a.alien_stairs, p3a.deck_sound, p3a.door_types, p3a.hiding_kinds | p1.navigation, p2.reachability, p2.escape_and_power, p2.jumpscare, p2.procedural_rig, p2.back_to_menu, art.listener, art.kit, p3a.deck_reachability, p3a.health_hazards, p3a.module_variants, p3a.life_support_seal, ship.generated, restart.memory |
| `alien_rig` | Lauscher-Modell: prozedurales Rig, Bein-IK, Merkmale | jumpscare, alien_ai | p2.procedural_rig, art.listener | p1.listener, p1.radio, p1.locker, p1.catch, p2.director, p2.jumpscare, p2.alien_unstuck, p2.demo_pass, p3a.alien_stairs, p3a.deck_sound, p3a.door_types, p3a.hiding_kinds |
| `navigation` | Navmesh-Bake, Erreichbarkeit | alien_ai, director | p1.navigation, p2.reachability, p2.alien_unstuck, art.kit, p3a.deck_reachability, p3a.alien_stairs, p3a.door_types, p3a.life_support_seal, ship.generated | p1.listener, p1.radio, p1.locker, p1.catch, p2.director, p2.demo_pass, p2.back_to_menu, p3a.deck_sound, p3a.hiding_kinds |
| `doors` | Türen, Schlösser | navigation, vision, stimulus, items, alien_ai | p1.door_walk, p1.navigation, p2.reachability, p2.items, p3a.door_types, p3a.life_support_seal | p1.vision, p1.stimulus, p1.listener, p1.radio, p1.bottle, p1.locker, p1.catch, p2.seed_distribution, p2.machine_noise, p2.footsteps, p2.director, p2.alien_unstuck, p2.demo_pass, art.kit, p3a.distribution_seeds, p3a.deck_reachability, p3a.alien_stairs, p3a.deck_sound, p3a.health_hazards, p3a.hiding_kinds, p3a.sections_p311, ship.generated |
| `level_graybox` | Graubox-Karte und Level-Basisklasse (GrayboxLevel) | **kritisch: volle Suiten p1, p2, restart** | p1.navigation, restart.memory | - |
| `level_slice` | Slice-Karte: Module, Layout, Spawnpunkte | navigation, dressing, items, escape, director, lore, footsteps, lights | p2.layout, p2.seed_distribution, p2.reachability | p1.navigation, p1.radio, p1.bottle, p2.footsteps, p2.items, p2.documents, p2.escape_and_power, p2.director, p2.alien_unstuck, p2.demo_pass, p2.back_to_menu, art.palette, art.flicker, art.power_lights, art.shadow_proxies, art.colors, art.room_materials, art.kit, p3a.distribution_seeds, p3a.deck_reachability, p3a.alien_stairs, p3a.door_types, p3a.power_v2, p3a.health_hazards, p3a.life_support_seal, ship.generated |
| `dressing` | Level-Optik: Wandmodule, Möbel, Props, Maschinenmodelle | navigation, items, cutaway, art_budget | p2.alien_unstuck, p2.demo_pass, art.shadow_proxies, art.room_materials | p1.navigation, p1.radio, p1.bottle, p2.seed_distribution, p2.reachability, p2.items, art.art_check, art.kit, p3a.distribution_seeds, p3a.deck_reachability, p3a.alien_stairs, p3a.door_types, p3a.health_hazards, p3a.life_support_seal, ship.generated |
| `kit` | Raum-Baukasten (P3-01): Kit-Teile, Sektions-Varianten, Decal-Atlas, KitBuilder | dressing, cutaway, art_budget | art.kit | p2.alien_unstuck, p2.demo_pass, art.art_check, art.shadow_proxies, art.room_materials |
| `items` | Inventar, Items, Aufheben/Werfen/Ablegen | hud, escape, alien_ai | p1.radio, p1.bottle, p2.seed_distribution, p2.items, p3a.distribution_seeds, p3a.door_types, p3a.health_hazards | p1.listener, p1.locker, p1.catch, p2.documents, p2.escape_and_power, p2.director, p2.settings_and_menus, p2.alien_unstuck, p2.demo_pass, p3a.alien_stairs, p3a.deck_sound, p3a.body_feedback, p3a.hiding_kinds |
| `hiding` | Spinde (Verstecken, Atmen, Spindprüfung) | alien_ai, camera, vision | p1.locker, p3a.hiding_kinds, p3a.module_variants | p1.vision, p1.door_walk, p1.listener, p1.radio, p1.catch, p2.director, p2.alien_unstuck, p2.demo_pass, p3a.alien_stairs, p3a.deck_sound, p3a.door_types, p3a.sections_p311 |
| `lore` | Dokumente, Archiv | escape, hud, menus | p2.documents | p2.items, p2.escape_and_power, p2.settings_and_menus, p2.credits, p2.back_to_menu, p3a.body_feedback, menu.back_to_menu |
| `escape` | Fluchtroute, Konsolen, Countdown | run_end, power, playtest | p2.escape_and_power | p1.catch, p2.layout, p2.jumpscare, art.power_lights, p3a.player_connectors, p3a.power_v2, p3a.health_hazards, p3a.life_support_seal, restart.memory |
| `power` | PowerGrid, Strom umleiten, Sicherungen | escape, lights | p2.layout, p2.escape_and_power, art.power_lights, p3a.player_connectors, p3a.power_v2, p3a.life_support_seal | art.palette, art.flicker, art.colors |
| `director` | Director (Spannung, Zielgebiete) | alien_ai | p2.director, p2.back_to_menu | p1.listener, p1.radio, p1.locker, p1.catch, p2.alien_unstuck, p2.demo_pass, p3a.alien_stairs, p3a.deck_sound, p3a.door_types, p3a.hiding_kinds |
| `audio` | Sfx-Klangbank, Ambience, Maschinenbrummen | footsteps, alien_ai, jumpscare, hiding | p2.machine_noise, p2.demo_pass, p3a.sections_p311 | p1.listener, p1.radio, p1.locker, p1.catch, p2.footsteps, p2.director, p2.jumpscare, p2.alien_unstuck, p3a.alien_stairs, p3a.deck_sound, p3a.door_types, p3a.hiding_kinds, p3a.module_variants |
| `hud` | HUD, Dokumentansicht, Tastenhinweise | items, lore, settings | p2.items, p2.documents, p2.settings_and_menus, p3a.body_feedback | p1.radio, p1.bottle, p2.seed_distribution, p2.jumpscare, art.quality, art.flicker, art.post_fx, art.highlight, p3a.distribution_seeds, p3a.door_types, p3a.health_hazards |
| `menus` | Haupt-/Pausenmenü, SceneLoader, Ladebildschirm, Übersetzungen | settings, credits, run_end | p2.settings_and_menus, p2.credits, p2.back_to_menu, menu.back_to_menu | p1.catch, p2.escape_and_power, p2.jumpscare, art.quality, art.flicker, art.post_fx, art.highlight, p3a.health_hazards, p3a.body_feedback, restart.memory |
| `settings` | GameSettings, Grafikstufen, Optionen | post_fx, lights, highlight, menus, jumpscare | p2.settings_and_menus, p2.jumpscare, art.quality, art.flicker, art.post_fx, art.highlight, p3a.body_feedback | p2.credits, p2.back_to_menu, art.palette, art.power_lights, art.colors, p3a.power_v2, menu.back_to_menu |
| `credits` | Reiter Lizenzen & Credits | menus | p2.credits | p2.settings_and_menus, p2.back_to_menu, menu.back_to_menu |
| `jumpscare` | Jumpscare | run_end | p2.jumpscare | p1.catch, p2.escape_and_power, p3a.health_hazards, restart.memory |
| `post_fx` | Post-FX (Grain, Vignette, Aberration, Wackeln) | jumpscare | art.post_fx, p3a.body_feedback | p2.jumpscare |
| `run_end` | Tod, Run-Ende-Bildschirm, Neustart | playtest, menus | p1.catch, p2.escape_and_power, p2.jumpscare, p3a.health_hazards, restart.memory | p2.settings_and_menus, p2.credits, p2.back_to_menu, menu.back_to_menu |
| `playtest` | Playtest-Log, Fragebogen | - | p2.escape_and_power, p3a.health_hazards | - |
| `art_palette` | Palette, Signalfarben, Materialien | lights, art_budget, flashlight, dressing | art.palette, art.flashlight, art.colors | p1.vision, p2.items, p2.alien_unstuck, p2.demo_pass, art.art_check, art.flicker, art.power_lights, art.shadow_proxies, art.room_materials, art.kit, p3a.power_v2 |
| `art_budget` | Art-Check, Budgets | - | art.art_check, art.room_materials, art.kit | - |
| `lights` | Raumlicht, Flackern, Notlicht, Status-Lampen | power | art.palette, art.flicker, art.power_lights, art.colors, p3a.power_v2 | p2.layout, p2.escape_and_power, p3a.player_connectors, p3a.life_support_seal |
| `cutaway` | Wand-Cutaway-Shader, Schattenkopien | dressing | art.shadow_proxies | p2.alien_unstuck, p2.demo_pass, art.room_materials |
| `highlight` | Interaktions-Hervorhebung | items | art.highlight | p1.radio, p1.bottle, p2.seed_distribution, p2.items, p3a.distribution_seeds, p3a.door_types, p3a.health_hazards |
| `decks` | Mehrere Decks: Decks, Deck-Sicht, Schall über Decks (P3-02) | stimulus, alien_ai, vision, ship | p3a.deck_layout, p3a.player_connectors, p3a.deck_sound, p3a.power_v2, ship.generated | p1.vision, p1.door_walk, p1.stimulus, p1.listener, p1.radio, p1.bottle, p1.locker, p1.catch, p2.machine_noise, p2.footsteps, p2.director, p2.alien_unstuck, p2.demo_pass, p3a.generator_determinism, p3a.generator_seeds, p3a.distribution_seeds, p3a.deck_reachability, p3a.alien_stairs, p3a.door_types, p3a.hiding_kinds, p3a.module_variants, p3a.sections_p311 |
| `ship` | Schiffskarte: Decks, Verbinder (Treppe, Aufzug, Leiter), Test-Schiff, Generator | navigation, decks | p3a.generator_determinism, p3a.generator_seeds, p3a.distribution_seeds, p3a.deck_layout, p3a.deck_reachability, p3a.alien_stairs, p3a.player_connectors, p3a.module_variants, p3a.sections_p311, ship.generated | p1.navigation, p2.reachability, p2.alien_unstuck, art.kit, p3a.deck_sound, p3a.door_types, p3a.power_v2, p3a.life_support_seal |

