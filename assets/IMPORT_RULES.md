# Import-Regeln (P2-01, ergänzt im Art-Pass AP-02)

Verbindlich ist `docs/DERELICT_ArtDirection.md` (Abschnitte 3 und 6). Diese Datei fasst die
Regeln für den Import zusammen. Die Budgets stehen zusätzlich als Resource in
`res://resources/art/budgets.tres` (Klasse `ArtBudgets`) und werden automatisch geprüft:

- Kommandozeile: `godot --headless --path . -- --test=art --report=res://docs/ART_CHECK.md`
- Editor: `res://tools/art_check_tool.gd` öffnen, Datei > Ausführen (Strg+Umschalt+X).

Beide listen jede Textur und jedes Modell, das der Slice lädt (Abhängigkeiten ab Slice-Level, Spieler, Lauscher, HUD, Jumpscare
und Hauptmenü; ohne die Phase-1-Graubox) und alle Verstöße.

## Ordner

| Ordner | Inhalt |
| --- | --- |
| `res://art/trims/` | Trim-Sheets (höchstens 3: Wand/Paneel, Metall/Rohr/Maschine, Medbay-Kunststoff) |
| `res://art/decals/` | Decal-Atlas (Schablonenschrift, Sektionscodes, Gelb-Schwarz, Logos, Öl, Kratzer, Blut, Schleim) |
| `assets/models/` | Modelle (glTF 2.0) |
| `assets/materials/`, `resources/art/materials/` | Materialien als `.tres`; Grundmaterialien der Palette liegen in `resources/art/materials/` |
| `assets/decals/` | Einzel-Decals bis zum Atlas |
| `assets/audio/` | Sounds |

# ANNAHME (Spieleautor): `assets/` bleibt für bestehende Kits, `art/` kommt für Trims und Decals neu dazu.

## Modelle

- **Format:** glTF 2.0 (`.glb`). 1 Einheit = 1 m, +Y oben, Pivot an der Rasterecke am Boden.
- **Raster des Baukastens:** 2 m in X/Z, Wandhöhe 3 m, Türöffnung 2 m.
  # ANNAHME: Der Slice baut Wände und Böden weiter prozedural im 1-m-Raster (Kollision und Wege bleiben gleich); die Paneele im Shader sind 2 m breit.
- **Fasen** 2–4 cm an sichtbaren Außenkanten; Form aus Geometrie, nicht aus Normal-Maps.
- **Kollision** nur über Godot-Import-Suffixe im Objektnamen: `-col`, `-colonly`, `-convcolonly`. Kollision auf Ebene 1 (World).
- **Mesh-LODs** beim Import aktiv lassen. Wiederholte Kleinteile (Schellen, Halter) als `MultiMesh`.
- **Animationen** kommen mit dem Modell (gebackene Clips) oder werden prozedural erzeugt (IK).

### Dreiecks-Budgets (Art Direction 6.1)

| Element | Dreiecke |
| --- | --- |
| Kit-Teil (Wand, Boden, Rohr) | 200–1.500 |
| Kleines Prop (< 1 m) | 300–1.500 |
| Mittleres Prop (Möbel, Gerät) | 1.500–6.000 |
| Hero-Asset (höchstens 6 im Slice) | 8.000–20.000 |
| Alien | 15.000–25.000 |
| Drohne (Brüter) | 2.000–4.000 |
| Gleichzeitig sichtbar (Niedrig) | höchstens ca. 250.000, ca. 1.000 Draw Calls |

## Texturen (Art Direction 3.3 und 6.2)

| Typ | Größe | Anzahl |
| --- | --- | --- |
| Trim-Sheets (Albedo, Normal, ORM) | 2048 | höchstens 3 |
| Kachelbare Materialien | 1024 | höchstens 6 |
| Decal-Atlas | 2048 | 1 |
| Hero-Assets | 1024 (Kryo- und Rettungskapsel bis 2048) | |
| Kleine Props | 512–1024 | |
| Aliens | 2048 | |

- **VRAM-Kompression** für alle 3D-Texturen, **Mipmaps an**.
- Texeldichte 256 px/m (Umgebung), 512 px/m (Hero-Assets, die im Jumpscare sichtbar sein können).
- Rauheit und Metall-Masken tragen das Material; Normal-Maps nur für Fugen, Nieten und Fasen. Keine 4K-Texturen, keine Fotoscan-Mikrodetails.
- Slice-Ziel: unter ca. 1,5 GB Texturspeicher; höchstens ca. 20 Materialien pro Raum, 3 Grundmaterialien plus Trims und Decals.

## Materialien und Farben (Art Direction 3.1 und 3.2)

- Albedo zwischen ca. `#1A1A1A` und `#C8C8C8` (außer Markierungen und Decals). Kontrast entsteht im Licht.
- Signalfarben nur aus der Palette `res://resources/art/palette.tres` (`ArtPalette`): Kaltweiß (Taschenlampe), Rot (Notlicht, Gefahr), Bernstein (Information, benutzbar), Gelb-Schwarz (physische Gefahr, immer gestreift), neutral warm (Grundlicht mit Strom).
- **Verboten im Schiff:** Grün, Cyan, Magenta, Neonblau, Regenbogen-Effekte. Aliens tragen keine Signalfarbe.
- Kit-Packs werden auf die Palette umgestellt: `PropDefinition.palette_remap = true` ersetzt die Materialien beim Platzieren durch `palette_surface.gdshader` (entsättigt, Palettenton, Albedo-Grenzen, Emission nur Bernstein/neutral warm).

## Licht

- Schaltbares Licht ist dynamisch und **ohne Schatten**; kein gebackenes Direktlicht (`LightmapGI` höchstens für schwaches, immer vorhandenes Grundlicht). Keine einmal gerenderten Reflection Probes im Slice.
- Schatten werfen nur die Taschenlampe und wenige Schlüssellichter (Budget je Grafikstufe in `resources/quality/*.tres`).

## Audio, Lizenzen

- **Audio:** Loops als `.ogg`, Einzelsounds `.wav` oder `.ogg`. Bus: SFX/Ambience/Voice/UI/Jumpscare.
- **Lizenz:** Jede Datei sofort in `assets/LICENSES.md` eintragen. Kits (`assets/Sci-Fi_Starter_Kit/`, `assets/Vefects/`) nicht in öffentliche Repositories.
