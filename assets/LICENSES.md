# Asset-Lizenzen (P2-01)

Jedes Asset, das ins Projekt kommt, bekommt hier **sofort** eine Zeile.
Platzhalter heißen `placeholder_*` und sind im Code mit `# ASSET:` markiert.

**Wichtig:** Jede neue Zeile hier gehört auch in `res://resources/credits/asset_credits.json` (Reiter „Lizenzen & Credits" in Haupt- und Pausenmenü; der P2-Test prüft Pflichtfelder und Ordner).

| Asset | Ordner | Quelle | Lizenz | Link |
| --- | --- | --- | --- | --- |
| Sci-Fi Starter Kit (Wände, Böden, Props) | `assets/Sci-Fi_Starter_Kit/` | Creepy Cat | Eigene Lizenz, siehe `LICENSE.txt` im Ordner: Nutzung in Spielen erlaubt, **Namensnennung „Creepy Cat" nötig**, keine Weitergabe als Einzeldateien, kein KI-Training | Quelle offen (vom Spieleautor geliefert) |
| Free Blood VFX | `assets/Vefects/Free Blood VFX/` | Vefects | Eigene EULA, siehe `LICENSE.txt`: frei für Spiele, nur eingebettet im fertigen Spiel weitergeben | Quelle offen (vom Spieleautor geliefert) |
| `ambient.mp3`, `ambient_loop.ogg` (geschnitten), `breathing.mp3`, `heartbeat.mp3`, `mainmenu.mp3` | `assets/audio/` | Spieleautor | **CC0** (Angabe des Spieleautors) | – |
| Spinne „Spider“ aus dem *Easy Animated Enemy Pack (Jan 2019)*, als Lauscher-Modell | `assets/models/lauscher/spider.fbx` (Original-Paket unverändert unter `assets/Easy Animated Enemy Pack - Jan 2019-…/`) | Quaternius | **CC0 1.0** (siehe `License.txt` im Paket) | patreon.com/quaternius |
| Spielerfigur „Superhero Male“ (Universal Base Characters) und Animationen (Universal Animation Library, `UAL1_Standard`) | `assets/models/player/` (Originalpakete unverändert im Assets-Ordner) | Quaternius | **CC0 1.0** (laut Paket und Angabe des Spieleautors) | quaternius.com |
| Spielerfigur „SpaceSuit“ (Astronaut) aus dem *Ultimate Modular Men Pack*, per Import-Retargeting (SkeletonProfileHumanoid, BoneMaps in `resources/art/retarget/`) mit den UAL1-Animationen | `assets/models/player/spacesuit/quaternius_spacesuit.glb` (Download poly.pizza/m/3hC2i0CTuO, unverändert) | Quaternius | **CC0 1.0** | quaternius.com/packs/ultimatemodularcharacters.html |
| Modulare Sci-Fi-/Biotech-Teile (Modular SciFi MegaKit: Wandmodule WallAstra/WallBand als Raumverkleidung, Säulen, Props, Aliens/Kokons) und SciFi Essentials (Spind, Regale, Tisch, Tonnen …) | `assets/models/biotech/` (Kopien mit umgeschriebenen Textur-Pfaden, Präfix `mega_`/`ess_`) | Quaternius | **CC0 1.0** (laut Paket und Angabe des Spieleautors) | quaternius.com |
| Item-Modelle (Medkit, Keycard, Tasse, Energiezelle, Kanister, Koffer, Sender) aus SciFi Essentials | `assets/models/items/` (Kopien, Präfix `item_`, Texturen aus dem glTF-Ordner des Pakets in `items/textures/`) | Quaternius | **CC0 1.0** | quaternius.com |
| `placeholder_grime.png`, `placeholder_stain.png`, `placeholder_oil.png` | `assets/decals/` | Selbst erzeugt (Python-Skript, Rauschen) | Eigenes Werk, frei | – |
| Raum-Baukasten, eigene Teile (Rohre gerade/Bogen/T/Ventil, Kabelkanal, Käfiglampe, Notlicht, Terminal-Nische, Schott-Pfosten) | `assets/models/derelict/kit/` (gebaut von `tools/kit_build.gd`) | Selbst erzeugt (DERELICT) | Eigenes Werk, frei | – |
| Decal-Atlas `decal_atlas.png` (2048²): Schilder, Ziffern, Logo, Streifen, Pfeile aus `T_Decals.png` des Modular SciFi MegaKit (Quaternius, CC0) plus eigene prozedurale Flecken (Öl, Blut, Schleim, Kratzer, Schleifspuren, Gefahrenstreifen) | `assets/decals/` (gebaut von `tools/kit_build.gd`) | Quaternius (CC0 1.0) + eigenes Werk | quaternius.com |
| Eigene Modelle: Kryokammer (Körper, Deckel, Insasse), Rettungskapsel mit Startwiege, Startkonsole, Generatorblock, Transformator, Funkgerät, Flasche | `assets/models/derelict/` (Meshes in `meshes/`, gebaut von `tools/model_build.gd` mit `scripts/art/proc_mesh.gd`; Materialien `resources/art/materials/`) | Selbst erzeugt (DERELICT) | Eigenes Werk, frei | – |
| „80 CC0 creature SFX“ (Lauscher: Klicks, Knurren, Schreie, nasse Schrittanteile) | `assets/audio/sfx/listener_*.wav` | rubberduck (OpenGameArt) | **CC0 1.0** | opengameart.org/content/80-cc0-creature-sfx |
| „100 CC0 metal and wood SFX“ (Spind auf/zu, Schott, Lampenklick, Jumpscare-Schlag) | `assets/audio/sfx/locker_*.wav`, `door_slide.wav`, `player_flashlight_click.wav` | rubberduck (OpenGameArt) | **CC0 1.0** | opengameart.org/content/100-cc0-metal-and-wood-sfx |
| „60 CC0 sci-fi SFX“ (Wurf-Luftzug, Hochfahren, Schott-Servo) | `assets/audio/sfx/player_throw_whoosh.wav`, `power_up.wav` | rubberduck (OpenGameArt) | **CC0 1.0** | opengameart.org/content/60-cc0-sci-fi-sfx |
| „75 CC0 breaking, falling & hit SFX“ (Flasche) | `assets/audio/sfx/bottle_shatter_02/03.wav` | rubberduck (OpenGameArt) | **CC0 1.0** | opengameart.org/content/75-cc0-breaking-falling-hit-sfx |
| „Metal footsteps on concrete“ (Spieler- und Lauscher-Schritte) | `assets/audio/sfx/player_step_metal_*.wav`, `listener_step_*.wav` | Thimras (OpenGameArt) | **CC0 1.0** | opengameart.org/content/metal-footsteps-on-concrete |
| „Footsteps“ (weiche Schritte beim Schleichen) | `assets/audio/sfx/player_step_soft_*.wav` | GboxMikeFozzy (OpenGameArt) | **CC0 1.0** | opengameart.org/content/footsteps-0 |
| Schritte je Untergrund (Fliesen, Riffelblech, Gitterrost; gehen + schleichen), abgeleitet aus „Metal footsteps on concrete“ und „Footsteps“ plus eigene Synthese-Schichten (`tools/footstep_render.py`) | `assets/audio/sfx/player_step_tile_*.wav`, `player_step_plate_*.wav`, `player_step_grate_*.wav` | Thimras, GboxMikeFozzy (OpenGameArt), Bearbeitung selbst | **CC0 1.0** (Bearbeitung eigenes Werk, frei) | opengameart.org/content/metal-footsteps-on-concrete, opengameart.org/content/footsteps-0 |
| „Glass break“ (Flasche) | `assets/audio/sfx/bottle_shatter_01/03.wav` | Till Behrend (OpenGameArt) | **CC0 1.0** | opengameart.org/content/glass-break |
| „Frequency static sound effects“ (Funkrauschen) | `assets/audio/sfx/radio_static_loop.wav` | bretbernhoft (OpenGameArt) | **CC0 1.0** | opengameart.org/content/frequency-static-sound-effects |
| Synthetische Klänge (Alarm, Maschinenbrummen, Triebwerk) und Rückfall-Klänge | `scripts/core/sfx.gd` | Zur Laufzeit erzeugt | Eigenes Werk, frei | – |
| Shader (Menü-Glühen, Cutaway, Jumpscare-Verzerrung) | `assets/shaders/` | Selbst geschrieben | Eigenes Werk, frei | – |
| Poly-Haven-Modelle (glTF, 1K): Vintage Spacecraft Instrument (Michał Wiśniewski), Television 01 (Gabriel Radić), Television 02 (Benny Weimer), Utility Box 01/02, Steel Frame Shelves 01 (James Ray Cock), Worn Metal Rack (Luca B), Fire Alarm, Propane Tank (Slinc), Cassette Player (Oday Abuzaeed), Oil Tin (Niklas) | `assets/models/polyhaven/<id>/` | Poly Haven | **CC0 1.0** | polyhaven.com/a/<id>, [Lizenz](https://polyhaven.com/license) |
| Poly-Haven-Textur Blue Metal Plate (1K, Rob Tuytel), Albedo auf Palette gezogen (`*_palette_albedo.jpg`) | `assets/materials/blue_metal_plate/` | Poly Haven | **CC0 1.0** | polyhaven.com/a/blue_metal_plate |
| ambientCG-Materialien 1K-JPG: DiamondPlate001, MetalWalkway004, PaintedMetal004, Rubber004, Tiles133A (Albedo auf Palette gezogen, `*_palette_albedo.*`) | `assets/materials/<ID>/` | ambientCG (Lennart Demes) | **CC0 1.0** | ambientcg.com/a/<ID>, [Lizenz](https://docs.ambientcg.com/license/) |
| ambientCG-Decals 1K-PNG: Leaking012A, Leaking016A, Leaking019A (in Decals mit Alpha umgerechnet, `*_decal.png`) | `assets/decals/ambientcg/<ID>/` | ambientCG (Lennart Demes) | **CC0 1.0** | ambientcg.com/a/<ID> |

## Offen (liefert der Spieleautor)

- ~~Test-Asset für P2-01~~ erledigt am 2026-12-11 (Poly-Haven-Modelle, siehe Tabelle).
- **Sounds:** ~~Lauscher-Schreie, Hochfahren~~ erledigt am 2026-12-11 (OpenGameArt CC0, siehe Tabelle). Noch synthetisch: Maschinenbrummen, Countdown/Alarm, Triebwerk; Funknachricht (Intro) fehlt.
- **HDRI** (optional) für Reflexionen in `assets/hdri/`.

## Hinweis Original-Paket

Das Enemy-Pack enthält auch `.blend`-Dateien. Ohne eingerichteten Blender-Pfad meldet der Godot-Editor beim Import Warnungen dafür; das Spiel nutzt nur die kopierte `spider.fbx`.

## Hinweis Namensnennung

Das Sci-Fi Starter Kit verlangt eine Nennung von Creepy Cat. Steht seit 2026-12-11 im Reiter „Lizenzen & Credits" (oben in der Liste, als Pflicht-Namensnennung markiert).

## Hinweis Sounds (2026-12-11)

Alle Rohdateien kommen von OpenGameArt und stehen dort unter CC0 1.0. Sie liegen nicht im Projekt; `tools/audio_render.gd` hat sie offline geschnitten (Stille weg, Länge), in der Tonhöhe verschoben, teils geschichtet und auf -3 dB (Schreie -1 dB) normalisiert. Ergebnis: 39 WAV-Dateien (16 Bit, mono) in `assets/audio/sfx/`. Die Klangbank in `scripts/core/sfx.gd` bündelt Varianten zu `AudioStreamRandomizer` mit leichter Tonhöhen-/Lautstärkestreuung.
