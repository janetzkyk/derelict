# DERELICT – CC0-Asset-Analyse

Stand: 2026-12-11. Nur Recherche, **nichts wurde heruntergeladen oder importiert.**
Maßstab ist `docs/DERELICT_ArtDirection.md` (Cassette Futurism, Mid-Poly, Palette 3.1/3.2, Budgets 6.1/6.2) und `assets/IMPORT_RULES.md`.

**Lizenz-Spalte:** „CC0 ✔" heißt: Lizenz am 2026-12-11 auf der offiziellen Seite bzw. API der Quelle nachgelesen. Bei OpenGameArt ist das die Angabe des Uploaders (Plattform prüft nicht), deshalb „CC0 (Uploader)". Poly Haven und ambientCG sind als ganze Bibliothek CC0 ([Poly Haven License](https://polyhaven.com/license), [ambientCG License](https://docs.ambientcg.com/license/)).

**Passung:** ★★★ passt direkt zur Art Direction · ★★ passt nach Anpassung · ★ nur Notlösung/Blockout.
**Aufwand:** gering = Import + `palette_remap` · mittel = Textur auf 1K, Material umstellen, evtl. Pivot · hoch = Dezimieren in Blender oder Umbau.

---

## 1. Top-Empfehlungen

| # | Asset | Wofür | Quelle | Lizenz | Dreiecke | Passung | Aufwand |
| --- | --- | --- | --- | --- | ---: | --- | --- |
| 1 | [Vintage Spacecraft Instrument](https://polyhaven.com/a/vintage_spacecraft_instrument) | Bedienpult-Detail, Verteilerpult, Lore-Objekt. Fast wörtlich „Cassette Futurism" (Zeigerinstrumente, Schalter) | Poly Haven | CC0 ✔ | 13.279 | ★★★ | mittel (Hero oder auf ~6k dezimieren) |
| 2 | [Television 01](https://polyhaven.com/a/Television_01) / [Television 02](https://polyhaven.com/a/television_02) | Basis für das **CRT-Terminal** (Hero-Asset): dickes Röhrengehäuse, Bildschirm-Fläche bekommt den bestehenden CRT-Shader | Poly Haven | CC0 ✔ | 1.918 / 2.310 | ★★★ | gering–mittel (Holzanteile entsättigen, Screen-Material tauschen) |
| 3 | [Diamond Plate](https://ambientcg.com/list?q=diamond+plate) (z. B. DiamondPlate001, 005–009) | Kachelbares **Riffelblech** (Engineering-Boden, 1 von 6 Materialien) | ambientCG | CC0 ✔ | – | ★★★ | gering (1K-Version laden, Albedo auf `#5E6266` angleichen) |
| 4 | [Metal Walkway](https://ambientcg.com/list?q=metal+walkway) (MetalWalkway001–014) | **Gitterrost** über Kabelschächten (Alpha-Varianten vorhanden) | ambientCG | CC0 ✔ | – | ★★★ | gering |
| 5 | [Utility Box 01](https://polyhaven.com/a/utility_box_01) / [02](https://polyhaven.com/a/utility_box_02) | **Sicherungskasten** (Hero-Asset), Verteilerkästen an Wänden | Poly Haven | CC0 ✔ | 4.404 / 6.268 | ★★★ | mittel (Graffiti/Straßen-Aufkleber entfernen, eigene Decals) |
| 6 | [Cassette Player](https://polyhaven.com/a/cassette_player) | Audio-Log-Gerät für Lore-Dokumente, Item | Poly Haven | CC0 ✔ | 4.830 | ★★★ | gering |
| 7 | [Steel Frame Shelves 01/02](https://polyhaven.com/a/steel_frame_shelves_01), [Worn Metal Rack](https://polyhaven.com/a/worn_metal_rack) | Regale Lager/Engineering | Poly Haven | CC0 ✔ | 4.348 / 6.372 | ★★★ | gering |
| 8 | [Kenney Sci-Fi Sounds](https://www.kenney.nl/assets/sci-fi-sounds) | Terminal-Piepen, Maschinen, Türsignale (UI/SFX-Bus) | Kenney | CC0 ✔ | – | ★★ | gering (ggf. tiefer pitchen, analoger klingen lassen) |
| 9 | [80 CC0 Creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) + [Insect or Alien Scream](https://opengameart.org/content/insect-or-alien-scream) | Rohmaterial für **Lauscher-Schrei** (Jumpscare, offen laut `LICENSES.md`) und Klick-/Zisch-Laute | OpenGameArt (rubberduck, qubodup) | CC0 (Uploader) | – | ★★ | mittel (schichten, pitchen, Hall) |
| 10 | [100 CC0 Metal and Wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx) | Metalltüren, Schläge, Schlösser, fallende Teile (Ablenkung, Spinde) | OpenGameArt (rubberduck) | CC0 (Uploader) | – | ★★★ | gering |

**Kurzfazit:** Für Materialien (ambientCG) und kleine/mittlere Props (Poly Haven) gibt es sehr gute CC0-Quellen. **Keine** passende CC0-Quelle gefunden habe ich für die stilprägenden Hero-Assets **Kryo-Kapsel, Rettungskapsel, Schott mit Hydraulik und den Wand-Baukasten im Trim-Sheet-Look** – die bleiben Eigenbau (Blender) bzw. kommen aus dem vorhandenen Quaternius-Kit. Auch für **Schrift** gibt es kaum brauchbares CC0; die guten Stencil-/Technik-Fonts sind OFL (siehe 6).

---

## 2. 3D-Modelle

Alle Poly-Haven-Modelle: glTF verfügbar, Texturen in 1K/2K/4K/8K wählbar (immer **1K** laden, laut Budget 6.2), Dreiecke aus der Poly-Haven-API. Poly Haven ist realistisch texturiert; über `PropDefinition.palette_remap = true` werden die Materialien beim Platzieren auf die Palette gezogen. Dreiecke über 6.000 heißt: entweder einer der max. 6 Hero-Plätze oder in Blender dezimieren (Decimate/Planar, Ziel siehe Budget).

### 2.1 Geräte, Konsolen, Elektronik (Cassette-Futurism-Kern)

| Asset | Einsatz | Dreiecke | Budget-Klasse | Passung | Aufwand | Empfehlung |
| --- | --- | ---: | --- | --- | --- | --- |
| [Vintage Spacecraft Instrument](https://polyhaven.com/a/vintage_spacecraft_instrument) | Konsolen-Einsatz, Verteilerpult | 13.279 | Hero / dezimieren | ★★★ | mittel | **Ja** |
| [Television 01](https://polyhaven.com/a/Television_01) | CRT-Terminal-Basis | 1.918 | Mittleres Prop | ★★★ | gering | **Ja** |
| [Television 02](https://polyhaven.com/a/television_02) | CRT-Variante | 2.310 | Mittleres Prop | ★★★ | gering | **Ja** |
| [Cassette Player](https://polyhaven.com/a/cassette_player) | Audio-Log | 4.830 | Mittleres Prop | ★★★ | gering | **Ja** |
| [Portable Cassette Player](https://polyhaven.com/a/portable_cassette_player) | Item / Lore | 13.307 | dezimieren | ★★ | hoch | Optional |
| [Retro Multimeter](https://polyhaven.com/a/retro_multimeter) | Werkbank-Deko, Zeigerinstrument | 13.356 | dezimieren | ★★ | hoch | Optional |
| [Vintage Radio Transceiver](https://polyhaven.com/a/vintage_radio_transceiver) | Funkstation (Intro-Funknachricht) | 42.350 | über Budget | ★★★ Stil / ★ Budget | hoch | Nur mit starker Dezimierung |
| [Fire Alarm](https://polyhaven.com/a/fire_alarm) | Wand-Alarmgeber (rot = Gefahr passt) | 2.705 | Mittleres Prop | ★★★ | gering | **Ja** |
| [Security Camera 01](https://polyhaven.com/a/security_camera_01) / [02](https://polyhaven.com/a/security_camera_02) | Überwachung, Lore | 13.571 / 12.477 | dezimieren | ★★ | mittel | Optional |
| [Circuit Board](https://polyhaven.com/a/circuit_board) | Item (z. B. Ersatzteil) | 14.430 | dezimieren | ★★ (grüne Platine → entsättigen) | mittel | Optional |
| [Vintage Microscope](https://polyhaven.com/a/vintage_microscope), [Industrial Microscope](https://polyhaven.com/a/industrial_microscope) | Medbay/Labor | 20.631 / 16.598 | dezimieren | ★★ | hoch | Später |

### 2.2 Wand- und Technikteile

| Asset | Einsatz | Dreiecke | Passung | Aufwand | Empfehlung |
| --- | --- | ---: | --- | --- | --- |
| [Utility Box 01](https://polyhaven.com/a/utility_box_01) | Sicherungskasten | 4.404 | ★★★ | mittel | **Ja** |
| [Utility Box 02](https://polyhaven.com/a/utility_box_02) | Verteilerkasten | 6.268 | ★★★ | mittel | **Ja** |
| [Power Box 01](https://polyhaven.com/a/power_box_01) | Sicherungskasten als Hero (Tür ist geriggt → aufklappbar) | 21.272 | ★★★ | hoch (dezimieren auf < 20k) | Ja, falls Hero-Platz frei |
| [Industrial Pipe Lamp](https://polyhaven.com/a/industrial_pipe_lamp) | Wandlampe | 8.626 | ★★ | mittel | Optional |
| [Mounted Fluorescent Lights](https://polyhaven.com/a/mounted_fluorescent_lights) | Röhrenlampen (neutral warm) | 17.820 | ★★ | hoch | Optional |
| [Industrial Caged Sconce](https://polyhaven.com/a/industrial_caged_sconce) | **Käfig-Wandlampe** aus dem Kit-Grundsatz | 26.576 | ★★★ Stil / ★ Budget | hoch | Nur als Vorlage; besser selbst bauen |
| [Modular Industrial Pipes 01](https://polyhaven.com/a/modular_industrial_pipes_01) | Rohrsegmente | 12.340 (ganzes Set) | ★★ | mittel (einzeln ins 2-m-Raster bringen) | Prüfen |
| [Modular Pipes](https://polyhaven.com/a/modular_pipes) | Rohrbündel | 47.428 (Set) | ★★ | mittel | Prüfen |
| [Modular Electric Cables](https://polyhaven.com/a/modular_electric_cables) | Kabelkanäle | 42.078 (Set) | ★★ | mittel | Prüfen |
| [Rollershutter Door](https://polyhaven.com/a/rollershutter_door) | Rolltor im Frachtbereich | 1.104 | ★★ | gering | Optional |

### 2.3 Lager- und Werkstatt-Props

| Asset | Dreiecke | Passung | Aufwand | Empfehlung |
| --- | ---: | --- | --- | --- |
| [Steel Frame Shelves 01](https://polyhaven.com/a/steel_frame_shelves_01) / [02](https://polyhaven.com/a/steel_frame_shelves_02) | 4.348 | ★★★ | gering | **Ja** |
| [Worn Metal Rack](https://polyhaven.com/a/worn_metal_rack) | 6.372 | ★★★ | gering | **Ja** |
| [Ammo Box](https://polyhaven.com/a/ammo_box) | 4.382 | ★★ (als Transportkiste) | gering | Ja |
| [Oil Tin](https://polyhaven.com/a/oil_tin) | 2.834 | ★★★ | gering | Ja |
| [Propane Tank](https://polyhaven.com/a/propane_tank) | 5.238 | ★★★ (Druckbehälter = runde Form erlaubt) | gering | Ja |
| [Barrel 03](https://polyhaven.com/a/barrel_03) | 1.473 | ★★ | gering | Ja (Quaternius-Tonnen schon vorhanden) |
| [Medical Tape](https://polyhaven.com/a/medical_tape) | 1.408 | ★★ (Medbay-Kleinkram) | gering | Optional |
| [Wet Floor Sign](https://polyhaven.com/a/WetFloorSign_01) | 228 | ★ (Gelb als Fläche verstößt gegen 3.2) | gering | Nein |
| [Metal Toolbox](https://polyhaven.com/a/metal_toolbox), [Metal Tool Chest](https://polyhaven.com/a/metal_tool_chest) | 14.228 / 14.576 | ★★ | mittel | Optional |
| [Hand Truck](https://polyhaven.com/a/hand_truck), [Industrial Storage Cart](https://polyhaven.com/a/industrial_storage_cart) | 13.220 / 18.902 | ★★ (umgestürzte Wagen aus 2.1) | mittel | Optional |
| [Old Gas Mask](https://polyhaven.com/a/old_gas_mask) | 18.900 | ★★ (Lore/Leichenfund) | hoch | Später |
| [Korean Fire Extinguisher 01](https://polyhaven.com/a/korean_fire_extinguisher_01) | 9.913 | ★★ (koreanische Schrift entfernen) | mittel | Optional |
| [Portable Generator](https://polyhaven.com/a/portable_generator) | 26.419 | ★★ | hoch | Später |

### 2.4 Andere Kits

| Asset | Quelle | Lizenz | Passung | Bewertung |
| --- | --- | --- | --- | --- |
| [Space Station Kit](https://kenney.nl/assets/space-station-kit) (80+ Modelle, OBJ/FBX/glTF) | Kenney | CC0 ✔ | ★ | Low-Poly mit flachen, bunten Farben. Passt nicht zum Mid-Poly-Look; höchstens für schnelle Blockouts neuer Räume. |
| [Free CC0 Industrial 3D Models](https://3dmodelscc0.itch.io/free-cc0-industrial-3d-models) (12 Props: Kabeltrommel, Gasflasche, Hubwagen, Arbeitsleuchten …) | itch.io (3dmodelscc0) | CC0 (Uploader) | ★★ | Inhaltlich passend, aber Format, Dreiecke und Herkunft nicht angegeben (64-MB-RAR). Erst nach Download prüfen. |
| Quaternius Modular Sci-Fi MegaKit / Sci-Fi Essentials | Quaternius | CC0 ✔ | – | **Schon im Projekt** (`assets/models/biotech/`, `items/`). Keine erneute Suche nötig. |

---

## 3. Texturen und Materialien (kachelbar, max. 6 im Slice)

Alle ambientCG-Materialien gibt es in 1K mit Albedo, Normal, Roughness, Metalness, AO. Vor dem Einsatz entsättigen und Albedo auf die Palette 3.1 ziehen (Art Direction 3.4 empfiehlt genau diese beiden Quellen).

| Slot laut Art Direction 3.3 | Kandidaten | Quelle | Passung | Aufwand |
| --- | --- | --- | --- | --- |
| Riffelblech | [DiamondPlate001, 005–009](https://ambientcg.com/list?q=diamond+plate) (23 Varianten) | ambientCG | ★★★ | gering |
| Gitterrost | [MetalWalkway001–014](https://ambientcg.com/list?q=metal+walkway) | ambientCG | ★★★ | gering |
| Bodenplatte / Lack-Basis | [PaintedMetal001–017](https://ambientcg.com/list?q=painted+metal), [Metal Plate](https://polyhaven.com/a/metal_plate) | ambientCG, Poly Haven | ★★★ | gering |
| Blaugrau-Paneel (Kapseldeck) | [Blue Metal Plate](https://polyhaven.com/a/blue_metal_plate) | Poly Haven | ★★★ (Ton nahe `#4A5560`) | gering |
| Fliesen (Medbay) | [Tiles](https://ambientcg.com/list?q=tiles+white) (38 Treffer, z. B. Tiles107, Tiles133A–D) | ambientCG | ★★ (helle Fliesen auf max. `#C8C8C8` begrenzen) | gering |
| Gummi / Bodenbelag | [Rubber001–004](https://ambientcg.com/list?q=rubber) | ambientCG | ★★★ | gering |
| Verfall (optional) | [Painted Metal Shutter](https://polyhaven.com/a/painted_metal_shutter), [Rusty Painted Metal](https://polyhaven.com/a/rusty_painted_metal) | Poly Haven | ★★ (Rost stark zurücknehmen) | mittel |

**Trim-Sheets** (max. 3) gibt es als CC0 nicht in einer Form, die zum Raster und zur Palette passt. Empfehlung: selbst in Blender backen und dafür die obigen Materialien als Ausgangsbasis nehmen.

---

## 4. Decals (für den Decal-Atlas 2048)

| Inhalt | Kandidaten | Quelle | Lizenz | Passung | Bemerkung |
| --- | --- | --- | --- | --- | --- |
| Öl-/Wasser-Laufspuren | [Leaking 012–019 (A–C)](https://ambientcg.com/list?type=Decal&q=leaking) | ambientCG | CC0 ✔ | ★★★ | Ersetzt `placeholder_oil.png` / `placeholder_stain.png` |
| Weitere Schmutz-Decals | [ambientCG Decals](https://ambientcg.com/list?type=Decal) (127 Stück) | ambientCG | CC0 ✔ | ★★ | Viele sind Straße (Kanaldeckel, Fahrbahnlinien) → aussortieren |
| Blut | Vefects Free Blood VFX | Vefects | **kein CC0** (eigene EULA) | – | Schon im Projekt |
| Schablonenschrift, Sektionscodes, Gelb-Schwarz, Logo | – | – | – | – | **Selbst erzeugen** (aus Stencil-Font, siehe 6). Gelb-Schwarz-Streifen sind trivial prozedural. Fremd-Decals mit Marken nicht nutzen (Art Direction 2.4). |
| Schleim (Brüter) | – | – | – | – | Kein passendes CC0 gefunden; prozedural im Shader empfohlen |

---

## 5. Sounds

Offen laut `assets/LICENSES.md`: Lauscher-Schrei, Maschinenbrummen, Countdown/Alarm, Funknachricht, Hochfahren.

| Asset | Wofür | Quelle | Lizenz | Passung | Aufwand |
| --- | --- | --- | --- | --- | --- |
| [Sci-Fi Sounds](https://www.kenney.nl/assets/sci-fi-sounds) | Maschinen, Piepen, Türen | Kenney | CC0 ✔ | ★★ (eher „sauber" digital) | gering |
| [60 CC0 Sci-Fi SFX](https://opengameart.org/content/60-cc0-sci-fi-sfx) | Terminal, Beeps, Ambient-Stücke | OpenGameArt (rubberduck) | CC0 (Uploader) | ★★ | gering |
| [100 CC0 Metal and Wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx) | Metalltüren, Schläge, Schlösser, Fallen | OpenGameArt (rubberduck) | CC0 (Uploader) | ★★★ | gering |
| [80 CC0 Creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) | Alien-, Monster-, Insekten-, Schrei-Laute als Rohmaterial | OpenGameArt (rubberduck) | CC0 (Uploader) | ★★ (mit dem Mund erzeugt → stark bearbeiten) | mittel |
| [Insect or Alien Scream](https://opengameart.org/content/insect-or-alien-scream) | Lauscher-Schrei (Schicht) | OpenGameArt (qubodup) | CC0 (Uploader) | ★★★ | mittel |
| [Electronic Device Loop](https://opengameart.org/content/electronic-device-loop) | Basis für Maschinenbrummen | OpenGameArt (qubodup) | CC0 (Uploader) | ★★ | mittel (tiefer pitchen, schichten) |
| [qubodup audio CC0](https://opengameart.org/content/qubodup-audio-cc0) (Sammlung) | Fundgrube für weitere Einzelsounds | OpenGameArt | CC0 (Uploader) | ★★ | – |
| Freesound.org mit Filter „Creative Commons 0" | Maschinenraum-Ambience, Hydraulik, Alarm | Freesound | je Sound prüfen | ★★★ Auswahl | Manuell, Login nötig |

Für Freesound konnte ich die Einzelseiten nicht automatisch lesen; dort hat jeder Sound eine eigene Lizenz (CC0, CC-BY, CC-BY-NC). Nur mit dem Filter „Creative Commons 0" suchen und den Link in `LICENSES.md` eintragen.

---

## 6. Schriften

Echte CC0-Schriften im passenden Stil gibt es fast nur als Pixel-Fonts. Die stimmigen Stencil- und Technik-Schriften stehen unter der **SIL Open Font License (OFL)**: Einbetten im Spiel und kommerzielle Nutzung erlaubt, Lizenztext muss mitgeliefert werden, die Schrift darf nicht allein verkauft werden. Das ist kein CC0, aber für ein Spiel unproblematisch. Lizenz jeweils im Google-Fonts-Repository (`METADATA.pb`) nachgelesen.

| Schrift | Einsatz | Lizenz | Passung |
| --- | --- | --- | --- |
| [Saira Stencil One](https://fonts.google.com/specimen/Saira+Stencil+One) | Schablonenschrift Boden/Wand (`MED-02`, `NICHT BETRETEN`) | OFL ✔ | ★★★ |
| [Big Shoulders Stencil](https://fontsource.org/fonts/big-shoulders-stencil/install) | Schmale Stencil für Sektionscodes | OFL ✔ | ★★★ |
| Allerta Stencil, Stardos Stencil, Black Ops One | Alternativen | OFL ✔ | ★★ |
| Barlow Condensed | „schmale technische Grotesk" (2.4), auch fürs UI | OFL ✔ | ★★★ |
| Share Tech Mono / VT323 | CRT-Terminal-Text (bernstein) | OFL ✔ | ★★★ |
| [mno16](https://github.com/sevmeyer/mno16) | Mini-Monospace für Segmentanzeigen o. Ä. | **CC0** ✔ | ★ (sehr klein, Pixel-Look) |

`assets/fonts/` ist derzeit leer.

---

## 7. Ausgeschlossen (Lizenz passt nicht)

| Asset | Grund |
| --- | --- |
| [Ambient Spaceship Hums](https://opengameart.org/content/ambient-spaceship-hums) (dklon) | CC-BY 3.0, kein CC0 |
| [JC Sounds Mechanical Pack Vol. 1](https://opengameart.org/content/jc-sounds-mechanical-pack-vol-1) | CC-BY 4.0, kein CC0 |
| [Atmospheric Interaction Sound Pack](https://opengameart.org/content/atmospheric-interaction-sound-pack) | Lizenzfeld leer, nur in einer CC0-Sammlung gelistet → unklar |
| Megascans, Poliigon, CGTrader-Funde, Sonniss | Nicht CC0 bzw. laut Art Direction 3.4 stilistisch ausgeschlossen |

---

## 8. Automatisierte Suche (`tools/cc0_scout.gd`)

Das Skript fragt die öffentlichen Kataloge von Poly Haven und ambientCG ab (beide 100 % CC0, kein API-Schlüssel nötig), filtert nach Kategorien/Suchbegriffen und Dreiecks-Budget und schreibt `docs/ASSET_SCOUT.md`. Es lädt keine Assets.

```
godot --headless --path . --script res://tools/cc0_scout.gd
godot --headless --path . --script res://tools/cc0_scout.gd -- --out=res://docs/ASSET_SCOUT.md --max-tris=20000
```

- Suchbegriffe, Kategorien, Ausschluss- und Farb-Warnwörter stehen als Konstanten oben im Skript.
- Budget-Klassen wie Art Direction 6.1. „Farbe prüfen" markiert Tags wie green/blue/neon (Abschnitt 3.2).
- OpenGameArt, Kenney und Freesound sind nicht dabei: OpenGameArt sperrt automatische Abfragen, Kenney hat keine API, Freesound braucht einen eigenen API-Schlüssel.
- Getestet mit Godot 4.5.1 gegen nachgebaute API-Antworten; die echten APIs waren aus meiner Umgebung nicht erreichbar. Erster echter Lauf bitte beim Spieleautor.

---

## 9. Vorgehen beim Übernehmen

1. Asset in 1K bzw. glTF laden, nach `assets/models/<bereich>/` bzw. `assets/materials/`.
2. Sofort Zeile in `assets/LICENSES.md` (Quelle, Link, CC0).
3. `PropDefinition.palette_remap = true`, dann `--test=art` laufen lassen (Budget-Verstöße).
4. Drei Prüffragen der Art Direction (Graustufen, Silhouette 55°, Farbe).
