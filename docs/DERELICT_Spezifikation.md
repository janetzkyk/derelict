# DERELICT – Game-Design- und Technik-Spezifikation

> **An die Coding-KI:** Dieses Dokument ist die verbindliche Spezifikation für das Spiel DERELICT. Lies es vollständig, bevor du Code schreibst. Setze es Schritt für Schritt um, beginnend mit Abschnitt **10 „Aufgaben Phase 1: Prototyp“**. Baue nichts, was nicht in der aktuellen Phase steht.

## Inhalt

1. Anleitung für die Coding-KI
2. Vision und Design-Säulen
3. Kern-Gameplay-Loop
4. Kamera, Sicht und Steuerung
5. Das Raumschiff
6. Aliens
7. Fluchtwege
8. Items
9. Horror-Design, Story, Koop
10. Technische Architektur
11. Roadmap
12. Aufgaben Phase 1: Prototyp
13. Feste Entscheidungen

---

## 1. Anleitung für die Coding-KI

### Arbeitsweise

1. Bearbeite immer nur **eine Aufgabe** (z. B. P1-03). Erst wenn ihre Prüfkriterien erfüllt sind, folgt die nächste.
2. Nenne vor dem Coden kurz, welche Dateien du anlegst oder änderst.
3. Wenn das Dokument etwas offenlässt, triff die einfachste sinnvolle Annahme, schreibe sie als `# ANNAHME:` in den Code und nenne sie in deiner Antwort.
4. Keine Plugins oder Addons ohne Rückfrage. Einzige geplante Ausnahme: GodotSteam, erst ab Phase 2.
5. Das Projekt muss nach jeder Aufgabe im Editor ohne Fehler und ohne Warnungen zu fehlenden Typen starten.
6. Gib am Ende jeder Aufgabe an, wie man die Prüfkriterien im Editor selbst testet.

### Technik-Vorgaben

| Bereich | Vorgabe |
| --- | --- |
| Engine | Godot 4, aktuelle stabile Version (mindestens 4.7), Renderer Forward+ |
| Sprache | GDScript mit statischen Typen überall (`var speed: float = 3.0`, `func f(x: int) -> void`) |
| Plattformen | PC (Windows, Linux) und Steam Deck. Eingaben immer über die Input Map, nie fest verdrahtete Tasten |
| Sprache im Code | Englisch: Dateinamen, Klassen, Variablen, Kommentare. Texte im Spiel deutsch über Übersetzungsdateien (`tr()`) |
| Benennung | Dateien und Ordner `snake_case`, Klassen `PascalCase` mit `class_name`, Konstanten `UPPER_CASE`, Signale in Vergangenheitsform (`door_opened`) |
| Architektur | Szenen-Komposition, Daten als `Resource` (`.tres`), Kommunikation über Signale und Autoloads statt fester Knotenpfade (`get_node("../../")` vermeiden) |
| Multiplayer | Nicht in Version 1. Trotzdem spielrelevante Logik (Alien, Director, Stimulus, Generator) so bauen, dass sie später allein auf dem Host laufen kann. Zufall immer über die zentrale Seed-RNG in `RunState`, nie über globales `randi()` / `randf()` |
| Physik-Ebenen | 1 World, 2 Player, 3 Alien, 4 Interactable, 5 SoundOcclusion (in den Projekteinstellungen benennen) |
| Grafik | Phase 1: reine Graubox. Ab Phase 2: atmosphärischer Semi-Realismus im Cassette-Futurism-Look nach `DERELICT_ArtDirection.md` (Mid-Poly-Geometrie, Trim-Sheets, reduzierte PBR-Texturen mit Fokus auf Rauheit/Metall, extrem kontrastreiche dynamische Beleuchtung). Bei Widersprüchen zu älteren Grafik-Angaben gilt die Art Direction |

### Begriffe: Dokument → Code

| Im Dokument | Im Code |
| --- | --- |
| Spieler | `Player` |
| Alien, Archetyp | `Alien`, `AlienData` |
| Lauscher / Schatten / Brüter / Mimik / Koloss | `listener` / `shade` / `brood` / `mimic` / `brute` |
| Reiz (Geräusch, Licht, Wärme, Vibration) | `Stimulus`, Autoload `StimulusBus` |
| Director | Autoload `Director` |
| Sektion, Raum-Modul | `ShipSection`, `RoomModule` |
| Fluchtweg, Schritt | `EscapeRoute`, `EscapeStep` |
| Versteck | `HidingSpot` |
| Interaktives Objekt (Tür, Spind, Terminal) | `Interactable` |
| Dokument / Log | `LoreDocument` |
| Run, Seed | `RunState`, `run_seed` |

---

## 2. Vision und Design-Säulen

Der Spieler ist das letzte überlebende Crewmitglied auf dem havarierten Raumschiff DERELICT. Ein Alien, jedes Mal zufällig aus einem Pool gezogen, jagt ihn. Er findet Werkzeuge, lernt seinen Jäger kennen und entkommt über einen von mehreren Fluchtwegen.

- **Genre:** Survival-Horror. Einzelspieler zum Release, Koop (2–4 Spieler) als erstes großes Update. Runs von 20–45 Minuten, Permadeath pro Run.
- **Perspektive:** 2.5D, schräg von oben (ca. 55° Neigung), echte 3D-Szene.
- **Art Direction (ab Phase 2):** atmosphärischer Semi-Realismus im Cassette-Futurism-Look – analoges Industrie-Sci-Fi, Röhrenmonitore, offene Rohre, schwere Schotten, wenige ehrliche Materialien, hartes Licht. Details: `DERELICT_ArtDirection.md`.
- **Engine:** Godot 4. Zielplattformen PC (Steam) und Steam Deck.
- **Inspiration:** Monstrum (zufälliges Monster, mehrere Fluchtwege), Alien: Isolation (unbesiegbarer Jäger, AI Director), Darkwood (Top-down-Horror mit Sichtkegel). Art-Referenzen: *Alien* (1979), *Signalis*, *Routine*.

### Design-Säulen

1. **Du bist Beute, kein Held.** Das Alien ist nicht tötbar, höchstens kurz aufzuhalten. Endgültig vernichten lässt es sich nur über den Fluchtweg „Alien ins All“. Verstecken, Ablenken und Fliehen sind die Kernverben.
2. **Erkenne deinen Jäger.** Jedes Alien hat andere Sinne, Stärken und Schwächen. Der Spieler erfährt vorher nicht, welches Alien ihn jagt, und muss es im Run herausfinden.
3. **Jeder Run ist anders.** Alien, Raumanordnung, Item-Verteilung und Fundorte von Fluchtweg-Teilen werden pro Run aus einem Seed gemischt.
4. **Licht und Sound sind Ressourcen.** Die Taschenlampe hilft zu sehen, kann den Spieler aber verraten. Lärm ist Gefahr und Werkzeug zugleich.

---

## 3. Kern-Gameplay-Loop

Ablauf eines Runs als Zustandsfolge:

```
Run startet (zufälliges Alien, Seed)
  -> Erkunden / Items plündern
       -> [Alien bemerkt Spieler] -> Begegnung (verstecken, ablenken, fliehen)
            -> entkommen?  ja  -> Spieler weiß mehr über das Alien -> weiter erkunden
                           nein -> Tod -> Run-Statistik -> neuer Run mit neuem Seed und neuem Alien
  -> Alien erkennen (Spuren, Logs, Begegnungen)
  -> Fluchtweg wählen und dessen Schritte erfüllen
  -> Finale (laute Schlusssequenz) -> Flucht gelungen
```

Phasen eines Runs:

1. **Erwachen (0–3 Min.):** sicherer Startraum (Kryo-Bucht der Medbay), Taschenlampe, erster Funkspruch als Tutorial.
2. **Erkunden (3–15 Min.):** Sektionen durchsuchen, erste Items, erste Geräusche des Aliens.
3. **Identifizieren (laufend):** Spuren, Logs und Begegnungen zeigen, welches Alien es ist und was hilft.
4. **Fluchtweg ausbauen (15–40 Min.):** 3–5 Schritte quer über das Schiff, oft mit lauten Aktionen.
5. **Finale:** die letzte Sequenz (Kapselstart, Shuttle-Tanken, Countdown) ist eine bewusste Hetzjagd.

---

## 4. Kamera, Sicht und Steuerung

### Kamera

- `Camera3D` mit Perspektive und kleinem FOV (ca. 35°), Neigung ca. 55°.
- Folgt dem Spieler weich (Lerp), 1–2 m in Blickrichtung vorgeschoben.
- Später optional in 90°-Schritten drehbar (Q/E).
- Wände zwischen Kamera und Spieler werden per Shader ausgeblendet oder abgeschnitten (Cutaway).

### Sicht

- **Sichtkegel (100°):** Der Spieler sieht nur, was im Kegel seiner Blickrichtung mit freier Sichtlinie liegt. Alles außerhalb wird abgedunkelt.
- Das Alien wird nur gerendert, wenn es in Sichtlinie ist. Sonst verraten es nur Geräusche, Kamerawackeln oder flackerndes Licht.
- Geräusche außerhalb der Sicht erscheinen als kurze, ungenaue Richtungs-Indikatoren am Bildschirmrand.

### Steuerung (Twin-Stick-Prinzip)

| Aktion | Input-Map-Name | Maus/Tastatur | Controller |
| --- | --- | --- | --- |
| Bewegen | `move_forward`, `move_back`, `move_left`, `move_right` | WASD | Linker Stick |
| Blick/Lampe ausrichten | (Mausposition bzw. `look_*`) | Maus | Rechter Stick |
| Schleichen | `sneak` | Strg | L3 (Toggle) |
| Sprinten | `sprint` | Shift | LB |
| Interagieren | `interact` | E | A |
| Item benutzen | `use_item` | Linksklick | RT |
| Item werfen | `throw_item` | Rechtsklick | LT |
| Taschenlampe an/aus | `toggle_flashlight` | F | Y |
| Inventar-Slots | `slot_1` bis `slot_4` | 1–4 / Mausrad | Steuerkreuz |

Bewegungstempo bestimmt den Lärmpegel: Schleichen ist fast lautlos, Gehen leise, Sprinten laut und kostet Ausdauer.

---

## 5. Das Raumschiff

Die DERELICT besteht aus 8–10 Sektionen, verbunden über Korridore, Wartungsschächte und Aufzüge. Jede Sektion hat eine feste Identität, wird aber aus handgebauten Raum-Modulen zusammengesetzt, sodass jeder Run ein anderes Layout hat.

| Sektion | Typische Items | Besonderheit / Gefahr | Rolle für Fluchtwege |
| --- | --- | --- | --- |
| Brücke | Keycards, Logbücher, Schiffsplan | Zentrale Steuerung, oft verschlossen | Notsignal, Startcodes |
| Engineering Bay | Werkzeug, Sicherungen, Schweißgerät | Laute Maschinen überdecken Schritte, Hitzezonen | Energieverteilung, Andockklammern |
| Reaktorkern | Brennstäbe, Strahlenschutzanzug | Strahlung kostet Gesundheit ohne Anzug | Reaktor-Überlastung |
| Medbay | Medkits, Adrenalin, Sedativa | Startraum (Kryo-Bucht) | Kryo-Kapsel |
| Forschungslabor | Alien-Proben, Scanner, Chemikalien | Herkunft des Aliens, Hinweise auf seinen Typ | Lore, Hinweise |
| Crew-Quartiere | Radios, Batterien, Tagebücher | Viele Verstecke (Spinde, Betten) | Codes, Hinweise |
| Cargo Bay / Hangar | Kisten, Treibstoff | Groß, offen, schwer zu verstecken | Shuttle |
| Hydroponik | Wasser, Pflanzen | Dichte Vegetation als Sichtschutz, Nebel | – |
| Life Support | Filter, Ventile, Sauerstoffflaschen | Bereiche be-/entlüftbar | Bereiche abschotten |
| Rettungskapsel-Deck | – | Kapseln beschädigt oder ohne Energie | Rettungskapsel |
| Luftschleuse / EVA | Raumanzug, Sauerstoff | Außenbereich am Rumpf | Alien ins All |
| Wartungsschächte | Schrott, Kabel | Eng, manche Aliens passen nicht hinein | Schleichwege |

### Schiffssysteme

- **Energie:** Sektionen können stromlos sein (kein Licht, Türen manuell). Sicherungen in Engineering stellen Strom wieder her, das macht aber Lärm.
- **Türen:** normal, verschlossen (Keycard), verkeilt (Brecheisen), zuschweißbar (Schweißbrenner blockiert sie für manche Aliens).
- **Verstecke:** Spinde, unter Betten, Kisten, Kryo-Röhren. Nicht jedes Versteck wirkt gegen jedes Alien.

### Prozedurale Anordnung

- Feste Hauptachse (Brücke vorne, Engineering hinten, Hangar unten); Reihenfolge und Verbindungen dazwischen variieren.
- Jede Sektion wählt aus 3–5 handgebauten Raum-Varianten.
- Alles reproduzierbar aus `run_seed`.

---

## 6. Aliens

Zum Release 3 Aliens (Lauscher, Schatten, Brüter), Mimik und Koloss als Updates. Alle Aliens nutzen dieselbe Basis-Szene und unterscheiden sich nur über ihre `AlienData`-Resource plus wenige Spezialfähigkeiten.

### Archetypen

| Alien (Code-ID) | Sinne | Stärken | Schwächen | Erkennungszeichen |
| --- | --- | --- | --- | --- |
| Lauscher (`listener`) | Nur Gehör, sehr gut; blind | Sehr schnell, hört Sprinten über weite Distanz | Licht egal; Radios locken es zuverlässig weg | Klickgeräusche |
| Schatten (`shade`) | Gute Sicht im Dunkeln | Nutzt Schächte, löscht Lichter | Helles Licht (Leuchtfackel, Kamerablitz) vertreibt es kurz; Strom an = Sektion sicherer | Lampen flackern und gehen aus |
| Brüter (`brood`) | Geruch, mittel | Legt Nester, aus denen kleine Drohnen schlüpfen | Feuer zerstört Nester; langsam | Schleimspuren, Nester an Wänden |
| Mimik (`mimic`) | Sicht, gut | Imitiert Geräusche, tarnt sich als Objekt | Wärmescanner enttarnt es; Kälte lähmt es | Falsche Hilferufe |
| Koloss (`brute`) | Sicht und Vibration | Bricht Türen auf | Zu groß für Schächte; laut | Bodenbeben, zerstörte Türen |

### Alien-KI: Zustände

1. **Patrol:** wandert zwischen Sektionen, bevorzugt Orte mit jüngsten Geräuschen.
2. **Investigate:** geht zu einem Reiz und sucht dort eine Weile.
3. **Hunt:** hat den Spieler wahrgenommen, folgt der letzten bekannten Position.
4. **Search:** hat den Spieler verloren, durchsucht nahe Verstecke mit steigender Wahrscheinlichkeit.
5. **Retreat:** nach einer Schwäche (Licht, Feuer, Kälte) kurzer Rückzug, danach aggressiver.

### Director

Autoload `Director` kennt grob die Position des Spielers. Ist das Alien zu lange weit weg, schickt er es in die Nähe. Wurde der Spieler gerade lange gejagt, gibt er ihm eine Atempause. Der Director gibt dem Alien nur Hinweise (Zielgebiet), keine exakte Spielerposition.

---

## 7. Fluchtwege

Jeder Fluchtweg ist eine Kette aus 3–5 Schritten quer über das Schiff. Pro Run sind alle möglich, die benötigten Teile liegen zufällig verteilt.

| Fluchtweg (Code-ID) | Schritte | Risiko | Gut gegen |
| --- | --- | --- | --- |
| Rettungskapsel (`escape_pod`) | Strom ins Kapseldeck leiten, Startcode von der Brücke holen, Kapsel reparieren (Sicherung + Werkzeug), Start (60 s, laut) | Mittel | Allrounder |
| Shuttle (`shuttle`) | Treibstoff finden und tanken, Hangartor-Keycard, Andockklammern in Engineering lösen | Hoch | Brüter, Koloss |
| Notsignal und Kryoschlaf (`cryo_signal`) | Antenne reparieren, Notsignal von der Brücke senden, Kryo-Kapsel sichern, einfrieren | Niedrig | Mimik, Lauscher |
| Reaktor-Überlastung (`reactor`) | Strahlenanzug, Brennstäbe entfernen, Selbstzerstörung auslösen, dann in 3 Min. zu Kapsel oder Shuttle | Sehr hoch | Speedrun |
| Alien ins All (`airlock_kill`) | Köder in die Luftschleuse, Alien hineinlocken, Schleuse von außen öffnen. **Vernichtet das Alien** | Hoch | Lauscher, Schatten; nicht Koloss |

Regeln:

- Fortschritt eines entdeckten Fluchtwegs ist am Schiffsplan-Terminal sichtbar. **Ab Phase 3 ersetzt:** alle Fluchtwege sind ab Start spielbar, der Spieler wird nur über Hinweise in der Welt aufmerksam, Fortschritt zeigt nur der Zustand der Objekte; kein Questlog (siehe `docs/DERELICT_Phase3.md`, F5).
- Teile mehrerer Wege dürfen überlappen (z. B. Brücken-Keycard).
- Laute Schritte werden vorher angekündigt („Das wird laut. Fortfahren?“).

---

## 8. Items

Inventar: 4 Schnellslots plus separate Quest-Tasche. Jedes Item hat einen Lärmwert beim Benutzen. Große Items belegen beide Hände (dann keine Taschenlampe).

| Item | Kategorie | Wirkung | Alien-abhängig |
| --- | --- | --- | --- |
| Taschenlampe | Licht | Erweitert Sicht, braucht Batterie | Sicht-Aliens sehen den Strahl |
| Batterien | Ressource | Laden Taschenlampe, Radio, Scanner | – |
| Radio | Ablenkung | Ablegen, aus der Ferne auslösen, laute Störgeräusche | Stark gegen Lauscher, schwach gegen Mimik |
| Leuchtfackel | Licht/Abwehr | 30 s helles Licht, wirfbar | Vertreibt Schatten, lockt Sicht-Aliens |
| Glasflasche/Schrott | Ablenkung | Werfen erzeugt einmaligen Lärm | Gegen Lauscher |
| Bewegungsmelder | Info | Bewegung im Umkreis als Ping | Erkennt getarnte Mimik nicht |
| Wärmescanner | Info | Wärmequellen durch Wände | Enttarnt Mimik |
| Feuerlöscher | Abwehr | Nebelwolke, Kältestoß | Lähmt Mimik kurz |
| Schweißbrenner | Werkzeug/Abwehr | Türen zuschweißen, kurze Flamme | Zerstört Brüter-Nester; Koloss bricht durch |
| Brecheisen | Werkzeug | Verkeilte Türen/Kisten öffnen (laut) | – |
| Keycards | Quest | Öffnen Sektionen | – |
| Medkit | Heilung | Heilt, Anwendung dauert | – |
| Adrenalin | Notfall | Kurz Sprint ohne Ausdauer | – |
| Sedativum | Notfall | Leiser im Versteck | Gegen Lauscher-Suche |
| Kamera mit Blitz | Info/Abwehr | Blitz blendet, Foto liefert Lore | Stark gegen Schatten |

---

## 9. Horror-Design, Story, Koop

### Horror-Design

- **Sound zuerst:** `AudioStreamPlayer3D`, Alien-Schritte durch Wände gedämpft (Low-Pass je nach Wandanzahl).
- **Herzschlag und Atmung** werden lauter, wenn das Alien nah ist.
- **Licht:** strikte Licht- und Signal-Hierarchie (ab Phase 2): kaltweiße Taschenlampe als einzige helle Lichtquelle, rotes Notlicht bei Gefahr und Stromausfall, bernsteinfarbene Terminals und Status-Lampen für alles Benutzbare, Gelb-Schwarz für physische Gefahren. Flackernde Lampen und Stromausfälle bleiben. Details: Art Direction, Abschnitt 3.2.
- **Minimales HUD:** Gesundheit über Bildschirmränder, Ausdauer über Atmung.
- **Tod:** Jumpscare (siehe unten), dann Run-Statistik (Alien, Zeit, Fortschritt). Permadeath, keine Checkpoints.

### Jumpscare beim Tod

Wird der Spieler erwischt, wechselt das Spiel schlagartig aus der ruhigen Schrägsicht in eine Nahaufnahme des Aliens.

1. **Einfrieren (0 s):** Spielwelt pausiert, Eingaben gesperrt, Umgebungston bricht ab (0,1 s Stille vor dem Knall).
2. **Schnitt (0,1 s):** harter Kamerawechsel auf eine Jumpscare-Kamera vor dem Kopf des Aliens, wenige Zentimeter Abstand, FOV ca. 75°, nur von unten oder der Taschenlampe beleuchtet.
3. **Angriff (0,1–1,0 s):** Attack-Clip des Modells, falls vorhanden, sonst Vorstoß per Code. Dazu Kamera-Wackeln, kurzes Blitzen, Bildverzerrung per Shader, lauter alien-eigener Schrei.
4. **Schwarz (1,0–1,6 s):** Schnitt auf Schwarz, Herzschlag und Nachhall, dann Run-Statistik.

Regeln: jedes Alien mit eigenem Jumpscare und kleiner Zufallsvariation; Jumpscares nur beim Tod; Schrei auf eigenem Audio-Bus mit Limiter; Einstellungen „Jumpscare-Intensität“ (Voll / Reduziert) und „Lichtblitze aus“, Hinweis auf Blitzeffekte beim ersten Start; im Koop sieht nur der gefangene Spieler den Jumpscare.

### Story und Dokumente

- Die DERELICT ist ein Forschungs- und Frachtschiff des Biotech-Konzerns **Biotechnica**. Sie hat auf einem Außenposten Proben unbekannter Lebensformen aufgenommen.
- Im Forschungslabor ist eine Probe ausgebrochen. Biotechnica wollte die Fracht um jeden Preis zur Erde bringen.
- Der Spieler lag während des Ausbruchs im Kryoschlaf und hat als Einziger überlebt.
- Erzählt wird nur über kurze Dokumente (`LoreDocument`, höchstens 3–5 Sätze): Terminal-E-Mails, Notizen, Tagebücher, Audio-Logs.

| Dokumenttyp | Inhalt |
| --- | --- |
| Story | Gleicher roter Faden in jedem Run, Fundorte wechseln |
| Alien | Passt sich dem gezogenen Alien an, verrät indirekt seine Schwäche |
| Fluchtweg | Codes, Reparaturhinweise, benötigte Teile |
| Crew-Schicksal | Kurze persönliche Geschichten |

Gelesene Dokumente bleiben über Runs hinweg in einem Archiv im Hauptmenü gespeichert.

### Koop (erst als Update nach Release, nicht in Version 1)

- Bis 4 Spieler, online, Host-basiert (Listen-Server über Steam-Lobbys / GodotSteam).
- Der Host simuliert Alien, Director, Stimulus und Generator; Clients senden nur Eingaben. Der Host schickt nur den Seed, jeder Client baut das Schiff selbst.
- Solo = Host ohne Clients (derselbe Code-Pfad).
- Spieldesign: Alien skaliert mit Spielerzahl, Proximity-Voice geht als Geräusch in den `StimulusBus`, tote Spieler helfen begrenzt über Kameras, Rettungskapsel hat 2 Plätze, Shuttle 4.

---

## 10. Technische Architektur

Kernidee: Aliens, Items und Fluchtwege sind **Daten (Resources)**, nicht einzelne Spezialskripte. Ein neues Alien ist vor allem eine neue `.tres`-Datei plus Modell und Sounds.

### Ordnerstruktur

```
res://
  core/          # Autoloads: RunState, StimulusBus, Director
  player/        # player.tscn, inventory, vision cone
  aliens/
    base/        # alien.tscn, state machine, senses
    states/      # patrol.gd, investigate.gd, hunt.gd, search.gd, retreat.gd
    data/        # listener.tres, shade.tres, brood.tres
  items/
    data/        # flashlight.tres, radio.tres, bottle.tres, ...
    logic/       # use-Skripte pro Item
  interactables/ # interactable.gd, door, hiding_spot, terminal
  ship/
    rooms/       # handgebaute Raum-Module pro Sektion
    generator/   # ship_generator.gd
  escapes/       # EscapeRoute-/EscapeStep-Resources, escape_manager.gd
  lore/          # LoreDocument-Resources
  ui/
  debug/
```

### Systeme

- **Alien-KI:** `CharacterBody3D` + `NavigationAgent3D` + eigener Node-basierter Zustandsautomat (kein Plugin).
- **StimulusBus (Autoload):** zentrale Stelle für alle Reize. Schritte, Türen, Radios, Fackeln senden hierhin; jedes Alien filtert nach seinen Sinnen.
- **Sichtlinie:** Raycast vom Alien zum Spieler plus Lichtpegel am Spielerstandort.
- **ShipGenerator:** setzt Raum-Module (`PackedScene`) an Andockpunkten (`Marker3D`) zusammen und backt danach `NavigationRegion3D`.
- **Sichtkegel:** Shader-Overlay oder `SubViewport`-Maske; Objekte in Gruppe `hidden_outside_vision` werden außerhalb des Kegels ausgeblendet. Ab Phase 2 mit drei Zonen (Taschenlampenstrahl / Sichtkegel unbeleuchtet / außerhalb), siehe Art Direction, Abschnitt 5.2.
- **Interactable:** Basisklasse für Türen, Spinde, Terminals, Schalter.
- **EscapeManager:** prüft Fortschritt der `EscapeRoute`-Schritte und schaltet Ziele frei.

### Datenmodelle (Startversion)

Felder dürfen ergänzt, aber nicht umbenannt werden. Jede Klasse liegt in einer eigenen Datei.

```gdscript
# core/stimulus.gd
class_name Stimulus extends RefCounted
enum Type { SOUND, LIGHT, HEAT, VIBRATION }
var type: Type
var position: Vector3
var strength: float        # 0.0 bis 1.0, vor Entfernungsabfall
var source: Node           # Verursacher, darf null sein
```

```gdscript
# aliens/alien_data.gd
class_name AlienData extends Resource
@export var id: StringName                 # z. B. &"listener"
@export var display_name: String
@export var patrol_speed: float = 2.0
@export var hunt_speed: float = 5.5
@export var sight_range: float = 12.0      # 0 = blind
@export var sight_angle_deg: float = 90.0
@export var needs_light_to_see: bool = true
@export var hearing_radius: float = 15.0   # 0 = taub
@export var hearing_sensitivity: float = 1.0
@export var can_use_vents: bool = false
@export var breaks_doors: bool = false
@export var attracted_by: Array[Stimulus.Type] = []
@export var repelled_by: Array[Stimulus.Type] = []
@export var search_duration: float = 20.0
@export var presence_sounds: Array[AudioStream] = []
@export var jumpscare_sounds: Array[AudioStream] = []  # zufällig einer davon
@export var jumpscare_animation: StringName = &""     # leer = Vorstoß per Code
@export var jumpscare_fov: float = 75.0
```

```gdscript
# items/item_data.gd
class_name ItemData extends Resource
@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
@export var world_scene: PackedScene
@export var two_handed: bool = false
@export var use_noise: float = 0.0         # Lautstärke beim Benutzen, 0.0 bis 1.0
@export var max_charges: int = -1          # -1 = unbegrenzt
@export var use_script: Script             # Logik in use(user: Player) -> void
```

```gdscript
# escapes/escape_step.gd
class_name EscapeStep extends Resource
enum Condition { HAS_ITEM, POWER_ON, INTERACT_WITH, HOLD_FOR_SECONDS }
@export var description: String
@export var condition: Condition
@export var target_id: StringName          # Item-ID oder Interactable-ID
@export var noise_on_complete: float = 0.0
```

```gdscript
# escapes/escape_route.gd
class_name EscapeRoute extends Resource
@export var id: StringName
@export var display_name: String
@export var steps: Array[EscapeStep] = []
@export var destroys_alien: bool = false   # true nur für &"airlock_kill"
```

### Steam Deck

- Ziel: Steam-Deck-Verifizierung, stabile 40–60 FPS bei 1280×800.
- Forward+ mit Auflösungsskalierung (FSR) und Qualitätsstufen. Verbindliche Budgets (Dreiecke, Texturen, Schattenlichter) und Werte der Stufen Niedrig/Mittel/Hoch: Art Direction, Abschnitt 6.
- Vollständige Controller-Steuerung, Texte auf 7 Zoll gut lesbar, Schriftgröße einstellbar.

---

## 11. Roadmap

Jede Phase endet an einem Gate. Wird es nicht erreicht, wird an der Phase weitergearbeitet, statt Inhalt draufzulegen.

1. **Phase 1 – Prototyp:** Spieler mit Schrägkamera, Sichtkegel und Taschenlampe; ein Alien (Lauscher); Graubox-Level mit Verstecken und Radio.
   - Gate: Verstecken vor dem Lauscher macht schon in der Graubox Angst.
2. **Phase 2 – Vertical Slice:** 2 Sektionen im Cassette-Futurism-Look mit Licht und Sound; ein kompletter Fluchtweg (Rettungskapsel); Director; netzwerkfähige Architektur. Abschluss mit dem Art-Pass AP-01 bis AP-10 (Art Direction, Abschnitt 8).
   - Gate: Ein Run von Start bis Flucht ist spielbar und von Fremden getestet; Art-Gate (AP-10) bestanden.
3. **Phase 3 – Inhalte:** alle Sektionen aus dem `RoomModule`-Baukasten und den Trim-Sheets der Art Direction, ShipGenerator mit Seeds; 3 Aliens nach den Alien-Design-Richtlinien, alle 5 Fluchtwege, volle Itemliste; Lore-Dokumente.
   - Gate: feature-complete, jede Kombination aus Alien und Fluchtweg getestet.
   - Arbeitspakete P3-01 bis P3-26 in drei Teilphasen (3a Schiff, 3b Aliens, 3c Fluchtwege/Items/Lore) mit eigenem Gate: `docs/DERELICT_Phase3.md`. Phase-2-Plan: `docs/DERELICT_Phase2.md`.
4. **Phase 4 – Polish und Beta:** Balancing, Performance und erneute Prüfung der Art-Budgets, Steam-Deck-Verifizierung; Steam-Seite und Demo; Playtests.
   - Gate: keine Blocker-Bugs, Demo-Feedback eingearbeitet.
5. **Phase 5 – Release und Updates:** Launch auf Steam; erstes großes Update: Koop bis 4 Spieler; danach Mimik, Koloss und weitere Fluchtwege.

---

## 12. Aufgaben Phase 1: Prototyp

Zehn Aufgaben in fester Reihenfolge, alles in Graubox-Optik (einfache Formen, keine finalen Assets). Eine Aufgabe ist erst fertig, wenn alle Prüfkriterien erfüllt sind. Alle Zahlenwerte sind Startwerte und sollen als `@export`-Variablen einstellbar sein.

| ID | Aufgabe | Hängt ab von |
| --- | --- | --- |
| P1-01 | Projekt-Setup | – |
| P1-02 | Spielerbewegung | P1-01 |
| P1-03 | Schrägkamera und Wand-Cutaway | P1-02 |
| P1-04 | Taschenlampe und Sichtkegel | P1-03 |
| P1-05 | Graubox-Level und Navigation | P1-01 |
| P1-06 | StimulusBus und Spielergeräusche | P1-02 |
| P1-07 | Alien-Grundgerüst mit Zustandsautomat | P1-05, P1-06 |
| P1-08 | Lauscher-Verhalten | P1-07 |
| P1-09 | Verstecke, Radio, Wurfobjekt | P1-06, P1-08 |
| P1-10 | Tod, Neustart, Debug-Ansicht | P1-08 |

### P1-01 Projekt-Setup

- Godot-Projekt mit der Ordnerstruktur aus Abschnitt 10, Renderer Forward+, Physik-Ebenen benannt.
- Input Map mit allen Aktionen aus Abschnitt 4, jeweils Tastatur/Maus und Controller.
- Autoload `RunState` mit `run_seed: int` und einer zentralen `RandomNumberGenerator`.
- Leere Autoloads `StimulusBus` und `Director` anlegen.
- **Prüfung:** Projekt startet ohne Fehler; derselbe Seed liefert dieselbe Zufallsfolge.

### P1-02 Spielerbewegung

- `player.tscn`: `CharacterBody3D`, Kapsel-Kollision, Platzhalter-Modell.
- Tempo: schleichen 1,5 m/s, gehen 2 m/s (bis 2026-12-14: 3 m/s, sah nach Joggen aus), sprinten 5,5 m/s. Ausdauer 100, Sprint verbraucht 20/s, Regeneration 15/s nach 1 s Pause.
- Blickrichtung folgt der Maus (Raycast auf die Bodenebene) oder dem rechten Stick, unabhängig von der Laufrichtung.
- **Prüfung:** Alle drei Tempi funktionieren mit Tastatur und Controller; Sprint stoppt bei Ausdauer 0.

### P1-03 Schrägkamera und Wand-Cutaway

- `Camera3D` ca. 55° geneigt, FOV ca. 35°, folgt dem Spieler weich, 1–2 m in Blickrichtung versetzt.
- Wände zwischen Kamera und Spieler werden per Shader oder Materialwechsel transparent bzw. abgeschnitten.
- **Prüfung:** Der Spieler ist in jedem Raum des Testlevels immer sichtbar.

### P1-04 Taschenlampe und Sichtkegel

- `SpotLight3D` mit Schatten an der Spielerhand, an/aus per `toggle_flashlight`, Batterie 120 s Laufzeit.
- Sichtkegel 100°: außerhalb stark abgedunkelt. Objekte in Gruppe `hidden_outside_vision` werden außerhalb des Kegels oder ohne Sichtlinie ausgeblendet.
- Szene insgesamt sehr dunkel, nur einzelne Notlichter.
- **Prüfung:** Ein Testobjekt hinter dem Spieler oder hinter einer Wand ist unsichtbar und erscheint, sobald es im Kegel mit freier Sicht liegt.

### P1-05 Graubox-Level und Navigation

- Handgebautes Level: 6 Räume, 2 Korridore, ein Rundweg (damit man im Kreis fliehen kann), ein Wartungsschacht nur für den Spieler.
- `NavigationRegion3D` gebacken. Türen als einfache `Interactable` (öffnen/schließen, Geräusch 0,3).
- **Prüfung:** Ein `NavigationAgent3D` erreicht jeden Raum außer dem Schacht.

### P1-06 StimulusBus und Spielergeräusche

- `StimulusBus` mit `emit_stimulus(stimulus: Stimulus) -> void` und Signal `stimulus_emitted(stimulus: Stimulus)`.
- Schritte senden SOUND: schleichen 0,05, gehen 0,25, sprinten 0,7. Türen und Items senden ihren eigenen Wert.
- Wahrgenommene Stärke = `strength` × Abfall über Distanz × 0,5 pro Wand dazwischen (Raycast auf Ebene SoundOcclusion).
- **Prüfung:** Debug-Kreise zeigen jedes Geräusch mit Radius; durch eine Wand halbiert sich der Wert.

### P1-07 Alien-Grundgerüst mit Zustandsautomat

- `alien.tscn`: `CharacterBody3D`, `NavigationAgent3D`, lädt eine `AlienData`.
- Zustandsautomat mit einem Knoten pro Zustand: Patrol, Investigate, Hunt, Search, Retreat (Retreat vorerst leer).
- Sinne: Gehör über `StimulusBus` + `hearing_radius`; Sicht über Kegel + Raycast, mit `needs_light_to_see` gegen den Lichtpegel am Spieler.
- **Prüfung:** Zustandswechsel werden in einem Debug-Label über dem Alien angezeigt und folgen den Regeln aus Abschnitt 6.

### P1-08 Lauscher-Verhalten

- `listener.tres`: `sight_range` 0 (blind), `hearing_radius` 18, `hunt_speed` 6,0, reagiert nur auf SOUND und VIBRATION.
- Investigate: läuft zur Geräuschquelle, sucht dort 10 s. Hunt: folgt dem letzten lauten Geräusch des Spielers. Search: prüft nahe Verstecke mit steigender Wahrscheinlichkeit.
- Präsenz: Klickgeräusch alle 2–4 s über `AudioStreamPlayer3D` (Platzhalter-Sound reicht).
- **Prüfung:** Ein schleichender Spieler wird ab ca. 3 m bemerkt, ein sprintender ab ca. 15 m; Licht hat keinen Einfluss.

### P1-09 Verstecke, Radio, Wurfobjekt

- `HidingSpot` (Spind): Spieler steigt ein, Kamera wechselt in eine enge Ansicht, Spieler sendet nur Atemgeräusch 0,02.
- Radio (`ItemData`): ablegen, per Taste auslösen, sendet 8 s lang SOUND 0,9.
- Glasflasche: werfen mit Bogen, beim Aufprall SOUND 0,6.
- **Prüfung:** Ein Radio lockt den Lauscher zuverlässig in einen anderen Raum; im Spind wird man nur gefunden, wenn das Alien ihn in Search gezielt prüft.

### P1-10 Tod, Neustart, Debug-Ansicht

- Berührt das Alien den Spieler im Zustand Hunt: kurzer Todesbildschirm mit Zeit und Alien-Name, Taste für neuen Run mit neuem Seed.
- Debug-Overlay (F3): Zustand des Aliens, Seed, letzte Stimuli, FPS.
- **Prüfung:** Tod und Neustart funktionieren 10-mal hintereinander ohne Fehler und ohne wachsenden Speicherverbrauch.

---

## 13. Feste Entscheidungen

| Thema | Entscheidung |
| --- | --- |
| Spieltitel und Schiff | DERELICT |
| Konzern | Biotechnica (Biotech) |
| Grafikstil | Atmosphärischer Semi-Realismus im Cassette-Futurism-Look (ab Phase 2), echtes 3D, extrem kontrastreiches dynamisches Licht; Phase 1 reine Graubox |
| Alien tötbar? | Nur über den Fluchtweg „Alien ins All“ |
| Tod | Permadeath pro Run, keine Checkpoints |
| Story | Kurze Dokumente im Schiff, Archiv bleibt über Runs erhalten |
| Alien vorher bekannt? | Nein |
| Spielerzahl | Einzelspieler zum Release, Koop bis 4 Spieler als erstes Update |
| Plattformen | PC (Steam) und Steam Deck |
