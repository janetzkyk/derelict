# Asset-Lizenzen (P2-01)

Jedes Asset, das ins Projekt kommt, bekommt hier **sofort** eine Zeile.
Platzhalter heißen `placeholder_*` und sind im Code mit `# ASSET:` markiert.

| Asset | Ordner | Quelle | Lizenz | Link |
| --- | --- | --- | --- | --- |
| Sci-Fi Starter Kit (Wände, Böden, Props) | `assets/Sci-Fi_Starter_Kit/` | Creepy Cat | Eigene Lizenz, siehe `LICENSE.txt` im Ordner: Nutzung in Spielen erlaubt, **Namensnennung „Creepy Cat" nötig**, keine Weitergabe als Einzeldateien, kein KI-Training | Quelle offen (vom Spieleautor geliefert) |
| Free Blood VFX | `assets/Vefects/Free Blood VFX/` | Vefects | Eigene EULA, siehe `LICENSE.txt`: frei für Spiele, nur eingebettet im fertigen Spiel weitergeben | Quelle offen (vom Spieleautor geliefert) |
| `ambient.mp3`, `ambient_loop.ogg` (geschnitten), `breathing.mp3`, `heartbeat.mp3`, `mainmenu.mp3` | `assets/audio/` | Spieleautor | **CC0** (Angabe des Spieleautors) | – |
| Spinne „Spider“ aus dem *Easy Animated Enemy Pack (Jan 2019)*, als Lauscher-Modell | `assets/models/lauscher/spider.fbx` (Original-Paket unverändert unter `assets/Easy Animated Enemy Pack - Jan 2019-…/`) | Quaternius | **CC0 1.0** (siehe `License.txt` im Paket) | patreon.com/quaternius |
| Spielerfigur „Superhero Male“ (Universal Base Characters) und Animationen (Universal Animation Library, `UAL1_Standard`) | `assets/models/player/` (Originalpakete unverändert im Assets-Ordner) | Quaternius | **CC0 1.0** (laut Paket und Angabe des Spieleautors) | quaternius.com |
| Modulare Sci-Fi-/Biotech-Teile (Modular SciFi MegaKit: Säulen, Props, Aliens/Kokons) und SciFi Essentials (Spind, Regale, Tisch, Tonnen …) | `assets/models/biotech/` (Kopien mit umgeschriebenen Textur-Pfaden, Präfix `mega_`/`ess_`) | Quaternius | **CC0 1.0** (laut Paket und Angabe des Spieleautors) | quaternius.com |
| Item-Modelle (Medkit, Keycard, Tasse, Energiezelle, Kanister, Koffer, Sender) aus SciFi Essentials | `assets/models/items/` (Kopien, Präfix `item_`, Texturen aus dem glTF-Ordner des Pakets in `items/textures/`) | Quaternius | **CC0 1.0** | quaternius.com |
| `placeholder_grime.png`, `placeholder_stain.png`, `placeholder_oil.png` | `assets/decals/` | Selbst erzeugt (Python-Skript, Rauschen) | Eigenes Werk, frei | – |
| Prozedurale Platzhalter-Sounds (Klick, Tür, Alarm, Schrei, Start …) | `scripts/core/sfx.gd` | Zur Laufzeit erzeugt | Eigenes Werk, frei | – |
| Shader (Menü-Glühen, Cutaway, Jumpscare-Verzerrung) | `assets/shaders/` | Selbst geschrieben | Eigenes Werk, frei | – |

## Offen (liefert der Spieleautor)

- **Test-Asset für P2-01** (z. B. ein Prop von Poly Haven, CC0) als `.glb` nach `assets/models/`, danach Zeile hier ergänzen.
- **Sounds:** Lauscher-Schrei(e) für den Jumpscare (`AlienData.jumpscare_sounds`), Maschinenbrummen, Countdown/Alarm, Funknachricht (Intro), Hochfahren.
- **HDRI** (optional) für Reflexionen in `assets/hdri/`.

## Hinweis Original-Paket

Das Enemy-Pack enthält auch `.blend`-Dateien. Ohne eingerichteten Blender-Pfad meldet der Godot-Editor beim Import Warnungen dafür; das Spiel nutzt nur die kopierte `spider.fbx`.

## Hinweis Namensnennung

Das Sci-Fi Starter Kit verlangt eine Nennung von Creepy Cat. # ANNAHME: Kommt in den Abspann bzw. ins Hauptmenü („Credits"), sobald es einen gibt.
