# Import-Regeln (P2-01)

Ordner: `assets/models/`, `assets/materials/`, `assets/textures/`, `assets/decals/`, `assets/hdri/`, `assets/audio/`.
# ANNAHME (Entscheidung des Spieleautors): `assets/` statt `art/`; vorhandene Kits bleiben in ihren Ordnern.

- **Format:** glTF 2.0 (`.glb`). Maßstab 1 Einheit = 1 m, +Y oben, Pivot am Boden.
- **Kollision** nur über Godot-Import-Suffixe im Objektnamen: `-col`, `-colonly`, `-convcolonly`. Keine Kollision aus Render-Meshes ableiten. Kollision auf Ebene 1 (World).
- **Materialien:** `StandardMaterial3D` mit ORM-Textur (Occlusion/Roughness/Metallic in einer Datei). Texturen max. 2K, kleine Props 1K. Materialien als `.tres` in `assets/materials/`.
- **Budget pro Raum:** ca. 150.000 sichtbare Dreiecke, höchstens 4 schattenwerfende dynamische Lichter.
- **Animationen** kommen mit dem Modell (gebackene Clips) oder werden prozedural erzeugt (IK). Keine Hand-Keyframes.
- **Audio:** Loops als `.ogg` (MP3 hat Encoder-Lücken), Einzelsounds `.wav` oder `.ogg`. Bus: SFX/Ambience/Voice/UI/Jumpscare.
- **Lizenz:** Jede Datei sofort in `assets/LICENSES.md` eintragen.
- **Lightmaps:** `LightmapGI` braucht statische Geometrie in der Szene. Die Slice-Karte baut ihre Wände zur Laufzeit aus dem Layout; Backen lohnt erst, wenn die Kit-Meshes fest in den Raum-Modulen stehen (dann `LightmapGI` in `slice_level.tscn` einfügen und im Editor backen).
