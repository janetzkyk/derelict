# DERELICT – Plan Phase 2: Vertical Slice

> **An die Coding-KI:** Diese Datei ergänzt `DERELICT_Spezifikation.md`. Es gelten alle Regeln aus Abschnitt 1 der Spezifikation (Arbeitsweise, Technik-Vorgaben, Begriffe). Bearbeite die Aufgaben P2-01 bis P2-16 einzeln und in der Reihenfolge der Abhängigkeiten. Eine Aufgabe ist erst fertig, wenn ihre Prüfung erfüllt ist. Alle Zahlen sind Startwerte und werden als `@export` einstellbar gemacht.

## Ziel

Phase 2 macht aus dem Graubox-Prototyp ein kurzes, vollständiges Stück des echten Spiels: ein Run vom Aufwachen bis zur Flucht mit der Rettungskapsel, in finaler Optik und mit finalem Sound. Gegner bleibt der Lauscher (`listener`). Voraussetzung: Alle Aufgaben P1-01 bis P1-10 sind fertig.

## Umfang

- **Karte:** fest gebaut (noch kein Generator): Medbay (Start) → Korridor → Engineering Bay → Korridor → Rettungskapsel-Deck, dazu ein Wartungsschacht als Abkürzung. Medbay und Engineering in finaler Optik, Kapseldeck als kleiner Abschlussraum in finaler Optik.
- **Fluchtweg:** Rettungskapsel (`escape_pod`), vereinfacht auf 4 Schritte:
  1. Strom für das Kapseldeck in Engineering umleiten.
  2. Startcode finden (liegt im Slice im Büro der Medbay statt auf der Brücke).
  3. Sicherung und Werkzeug finden und die Kapsel reparieren.
  4. Start: 60 s Countdown, laut.
- **Systeme:** Raum-Module, Strom, Inventar mit UI, Dokumente mit Archiv, Fluchtweg-System, Director v1, Audio-Pass, Menüs, netzwerkfähige Struktur.
- **Nicht in Phase 2:** weitere Aliens, Schiffsgenerator, Koop-Netzwerkcode, Steam-Integration (GodotSteam).

## Übersicht

| ID | Aufgabe | Hängt ab von |
| --- | --- | --- |
| P2-01 | Asset-Pipeline und Import-Regeln | Phase 1 |
| P2-02 | Licht, Rendering, Qualitätsstufen | P2-01 |
| P2-03 | Raum-Module mit Andockpunkten | P2-01 |
| P2-04 | Medbay in finaler Optik | P2-02, P2-03 |
| P2-05 | Engineering Bay in finaler Optik | P2-02, P2-03 |
| P2-06 | Korridore, Schacht, Kapseldeck | P2-03 |
| P2-07 | Stromsystem | P2-05, P2-06 |
| P2-08 | Inventar und Interaktions-UI | Phase 1 |
| P2-09 | Dokumente und Archiv | P2-08 |
| P2-10 | Fluchtweg-System und Rettungskapsel | P2-07, P2-08 |
| P2-11 | Director v1 | P2-04 bis P2-06 |
| P2-12 | Audio-Pass | P2-04 bis P2-06 |
| P2-13 | Netzwerkfähige Struktur | P2-10, P2-11 |
| P2-14 | Menüs, Einstellungen, Run-Ende | P2-10 |
| P2-15 | Steam-Deck-Build und Performance | P2-02, P2-14 |
| P2-16 | Playtest-Build und Auswertung | alle |
| P2-17 | Lauscher-Modell mit prozeduraler Animation (vor P2-16 erledigen) | P2-01 |
| P2-18 | Jumpscare beim Tod (vor P2-16 erledigen) | P2-12, P2-14, P2-17 |

Hinweis für die KI: Bei Aufgaben, die finale Grafik brauchen (P2-04 bis P2-06), baust du Szenenstruktur, Kollision, Licht und Logik. Die Modelle liefert der Mensch; bis dahin nutzt du die Graubox-Formen bzw. die Test-Assets aus P2-01 als Platzhalter und markierst die Stellen mit `# ASSET:`.

---

## P2-01 Asset-Pipeline und Import-Regeln

- Format: glTF 2.0 (`.glb`), Maßstab 1 Einheit = 1 m, +Y oben, Pivot am Boden.
- Ordner `res://art/` mit `models/`, `materials/`, `textures/`, `decals/`, `hdri/`, `audio/`.
- Lizenzliste `res://art/LICENSES.md` (Spalten: Asset, Quelle, Lizenz, Link). Jedes importierte Asset bekommt dort sofort eine Zeile.
- Kollision über Godot-Import-Suffixe im Objektnamen (`-col`, `-colonly`, `-convcolonly`); keine Kollision aus Render-Meshes ableiten.
- Materialien als `StandardMaterial3D` mit ORM-Textur (Occlusion, Roughness, Metallic in einer Datei). Texturgröße maximal 2K, kleine Props 1K.
- Budget pro Raum (Startwert): ca. 150.000 sichtbare Dreiecke, höchstens 4 schattenwerfende dynamische Lichter.
- **Prüfung:** Ein Test-Asset (z. B. von Poly Haven) ist importiert, hat korrekte Größe, Kollision und Material und steht in `LICENSES.md`.

## P2-02 Licht, Rendering, Qualitätsstufen

- `WorldEnvironment`: Tonemapping AgX oder Filmic, Glow für Notlichter, SSAO, volumetrischer Nebel (`FogVolume` für Rauch und Dampf), sehr dunkle Grundhelligkeit.
- Statisches Licht mit `LightmapGI` backen. Dynamisch sind nur Taschenlampe, flackernde Lampen und Alarmlichter.
- `ReflectionProbe` pro Raum, `Decal`-Knoten für Schmutz, Blut, Kratzspuren und Warnschilder.
- Qualitätsstufen Niedrig / Mittel / Hoch als Resource. Niedrig ist das Steam-Deck-Ziel (kein SSAO, Nebel reduziert, Schattenauflösung halbiert, FSR-Skalierung an).
- **Prüfung:** Umschalten der Stufen zur Laufzeit funktioniert; auf Niedrig ist der FPS-Unterschied messbar.

## P2-03 Raum-Module mit Andockpunkten

- `RoomModule` (Szene mit Skript): Andockpunkte als `Marker3D` mit Namen `door_*`, Spawnpunkte für Items, Verstecke und Dokumente, Zugehörigkeit zu einer `ShipSection`.
- Ein `SliceLayout`-Skript setzt die Module fest aneinander, und zwar über dieselbe Andock-Funktion, die der Generator in Phase 3 nutzen wird. Danach Navigation backen.
- Items und Dokumente werden mit der Seed-RNG aus `RunState` auf die Spawnpunkte verteilt.
- **Prüfung:** Zwei verschiedene Seeds ergeben unterschiedliche Item-Positionen, derselbe Seed die gleichen.

## P2-04 Medbay in finaler Optik

- Räume: Kryo-Bucht (Startraum), Behandlungsraum, Büro (Startcode), Lager. Mindestens 4 Verstecke.
- Einstieg: Spieler wacht in der Kryo-Kapsel auf; ein kurzer Funkspruch (Audio-Log mit Untertitel) erklärt Ziel und Steuerung.
- **Prüfung:** Ohne Taschenlampe ist der Raum bedrohlich dunkel, mit Lampe gut lesbar; alle Interaktionen funktionieren mit Controller.

## P2-05 Engineering Bay in finaler Optik

- Maschinenhalle mit lauten Maschinen: Spielergeräusche dort × 0,5. Dazu Sicherungskasten und Verteilerpult für Strom.
- Mindestens ein Rundweg um Maschinenblöcke, damit man dem Alien im Kreis ausweichen kann.
- **Prüfung:** Der Lauscher hört einen gehenden Spieler in der Maschinenhalle spürbar später als im Korridor.

## P2-06 Korridore, Schacht, Kapseldeck

- Korridore mit Türen, Notlicht und zwei Seitenräumen. Wartungsschacht nur für den Spieler (Lauscher passt nicht hinein).
- Kapseldeck mit einer Rettungskapsel, Konsole und Countdown-Anzeige.
- **Prüfung:** Jeder Raum ist erreichbar; der Schacht ist für das Alien gesperrt.

## P2-07 Stromsystem

- Autoload oder Knoten `PowerGrid`: Sektionen sind bestromt oder nicht. Ohne Strom: Licht aus (nur Notlicht), Türen nur per Hand (langsamer, Geräusch 0,4), Terminals aus.
- Slice-Start: Kapseldeck ohne Strom. Umleiten am Verteilerpult in Engineering: 5 s Interaktion, danach lautes Hochfahren (SOUND 0,8).
- Signal `power_changed(section: StringName, powered: bool)`.
- **Prüfung:** Nach dem Umleiten gehen im Kapseldeck die Lichter an, und der Lauscher reagiert auf das Geräusch.

## P2-08 Inventar und Interaktions-UI

- 4 Schnellslots plus Quest-Tasche. Aufheben per `interact`; Benutzen, Werfen, Ablegen.
- Minimal-HUD: aktiver Slot und Batteriestand nur kurz eingeblendet. Interaktionshinweis am Objekt („E – Spind“ bzw. Controller-Symbol, je nach zuletzt benutztem Eingabegerät).
- Items im Slice: Taschenlampe, Batterie, Radio, Glasflasche, Medkit, Sicherung, Werkzeug, Keycard.
- **Prüfung:** Alle Items lassen sich mit Maus/Tastatur und Controller aufheben, benutzen und werfen.

## P2-09 Dokumente und Archiv

- `LoreDocument` (Resource): `id: StringName`, `title: String`, `text: String`, `type` (enum STORY, ALIEN, ESCAPE, CREW), optional `alien_id: StringName` und `audio: AudioStream`.
- Die Lese-Ansicht pausiert das Spiel nicht (Gefahr bleibt). Text groß und skalierbar.
- Archiv: gelesene IDs in `user://archive.cfg` speichern, im Hauptmenü ansehbar, bleibt nach dem Tod erhalten.
- Slice-Inhalt: 8 Dokumente (3 Story, 2 über den Lauscher, 2 zum Fluchtweg inkl. Startcode, 1 Crew-Schicksal). Text darf vorerst Platzhalter sein; Tonfall: Biotechnica stellt die Fracht über die Crew.
- **Prüfung:** Ein gelesenes Dokument erscheint nach Tod und Neustart im Archiv.

## P2-10 Fluchtweg-System und Rettungskapsel

- `EscapeManager` (Knoten im Level) wertet `EscapeRoute` / `EscapeStep` aus und sendet `step_completed(route_id: StringName, step_index: int)`.
- `escape_pod.tres` mit den 4 Schritten aus „Umfang“; Fortschritt am Terminal im Kapseldeck sichtbar.
- Laute Schritte fragen vorher nach („Das wird laut. Fortfahren?“).
- Countdown 60 s: Der Spieler muss im Kapseldeck überleben, dann Abschluss-Sequenz und Sieg-Bildschirm.
- **Prüfung:** Der Run ist nur in gültiger Reihenfolge abschließbar; jeder Schritt erscheint am Terminal.

## P2-11 Director v1

- Misst „Spannung“ von 0 bis 100: steigt bei Sichtkontakt, Jagd und Nähe, sinkt mit Zeit ohne Begegnung.
- Hohe Spannung länger als 60 s → das Alien bekommt ein Ziel weit weg (Atempause, ca. 45 s).
- Niedrige Spannung länger als 90 s → das Alien bekommt ein Zielgebiet in der Nähe des Spielers (nie die exakte Position).
- Werte als `@export`, Anzeige im Debug-Overlay.
- **Prüfung:** Die Phasen sind im Debug-Overlay sichtbar, und ein Spieler, der sich nur versteckt, bekommt nach spätestens 2 Minuten wieder Besuch.

## P2-12 Audio-Pass

- Audio-Busse: Master, Music, SFX, Ambience, Voice, UI; Lautstärke in den Einstellungen.
- Raum-Ambience pro Sektion, Hall per `Area3D`. Alien-Geräusche durch Wände mit Low-Pass gedämpft (gleiche Wandzählung wie im StimulusBus).
- Herzschlag und Atmung des Spielers steigen mit der Nähe des Aliens.
- Sounds aus freien Quellen; Lizenzen in `LICENSES.md`.
- **Prüfung:** Mit Kopfhörern lässt sich die Richtung des Aliens hinter einer Wand grob hören.

## P2-13 Netzwerkfähige Struktur

- Kein Netzwerkcode, nur Vorbereitung: Autoload `Net` mit `is_authority() -> bool` (Solo: immer `true`).
- Alien, Director, StimulusBus, PowerGrid, EscapeManager und Item-Verteilung ändern Zustand nur, wenn `Net.is_authority()` gilt.
- Spieleraktionen laufen über eine Methode pro Aktion (z. B. `request_interact(target_id: StringName)`), nicht über direkte Aufrufe aus UI oder Input in fremde Objekte. Diese Methoden lassen sich später als RPC markieren.
- Jedes interaktive Objekt hat eine stabile `id: StringName`.
- **Prüfung:** Kurzer Bericht der KI, welche Stellen später zu RPCs werden; keine Logik hängt an fest verdrahteten Knotenpfaden.

## P2-14 Menüs, Einstellungen, Run-Ende

- Hauptmenü: Neuer Run, Archiv, Einstellungen, Beenden. Pausemenü.
- Einstellungen: Grafikstufe, Auflösungsskalierung, Helligkeit (mit Kalibrierbild), Lautstärken, Untertitel, Textgröße, Tastenbelegung ansehen.
- Tod und Sieg: Run-Statistik (Zeit, Alien-Name, erfüllte Schritte, gelesene Dokumente).
- **Prüfung:** Kompletter Ablauf Menü → Run → Tod/Sieg → Menü ohne Fehler und komplett mit Controller bedienbar.

## P2-15 Steam-Deck-Build und Performance

- Export-Preset Linux; Test auf dem Steam Deck mit Stufe Niedrig bei 1280×800.
- Ziel: mindestens 40 FPS stabil im ganzen Slice, Ladezeit unter 20 s.
- Engpässe mit dem Godot-Profiler suchen; die KI dokumentiert die Messwerte pro Raum.
- **Prüfung:** Messwerte pro Raum liegen über 40 FPS; Texte sind auf dem Deck lesbar.

## P2-16 Playtest-Build und Auswertung

- Lokales Protokoll als CSV in `user://playtest/`: Todesorte, Zeit pro Schritt, Zahl der Begegnungen, genutzte Items.
- Kurzer Fragebogen am Run-Ende (Angst 1–5, Orientierung 1–5, Freitext).
- **Prüfung = Gate Phase 2:** Mindestens 5 fremde Tester spielen den Slice von Start bis Ende; mindestens 3 schaffen die Flucht in unter 30 Minuten, und die Angst-Bewertung liegt im Schnitt bei 4 oder höher.

## P2-17 Lauscher-Modell mit prozeduraler Animation

Hintergrund: Im Team kann niemand per Hand animieren. Der Lauscher wird deshalb komplett per Code bewegt (Godot 4.6+ IK-Modifier).

- Der Mensch liefert ein statisches oder einfach geriggtes Modell (Insekt/Spinne, 4–6 Beine). Fehlt das Skelett, legt die KI eine einfache Knochenkette pro Bein an oder beschreibt, wie man sie per Meshy-Auto-Rig erzeugt.
- Beine: pro Bein ein `TwoBoneIK3D` (oder `FABRIK3D`) mit Fußziel per Raycast auf den Boden. Schrittlogik: Ein Fuß springt nach vorne, wenn er zu weit vom Ruhepunkt entfernt ist; diagonale Beinpaare abwechselnd.
- Körper: leichtes Wippen abhängig vom Tempo; Kopf ruckt per `LookAtModifier3D` zur letzten Geräuschquelle (Investigate); Zucken alle paar Sekunden im Idle.
- Tempo und Schrittlänge hängen vom Zustand ab (Patrol langsam und tastend, Hunt schnell und hektisch).
- **Prüfung:** Füße rutschen auf geradem Boden nicht sichtbar, Kanten werden ohne Durchdringen überwunden, und der Kopf zeigt in Investigate auf die Geräuschquelle.

## P2-18 Jumpscare beim Tod

- Ablauf und Regeln aus „Jumpscare beim Tod“ (Spezifikation, Abschnitt 9) umsetzen: Einfrieren → Stille → harter Schnitt → Angriff → Schwarz → Run-Statistik.
- Szene `jumpscare.tscn` mit eigener `Camera3D`, eigenem Licht und `AnimationPlayer`; läuft mit `process_mode = PROCESS_MODE_ALWAYS`, während der Rest pausiert ist.
- Das Alien bekommt einen `Marker3D` namens `jumpscare_cam`; die Kamera wird dort platziert (kleine Zufallsabweichung bei Winkel und Abstand).
- Angriff: Hat `AlienData.jumpscare_animation` einen Namen, wird dieser Clip abgespielt; sonst Vorstoß per Code (Tween von Kopf bzw. Modell 0,4–0,6 m auf die Kamera zu in 0,15 s) plus Kamera-Rückruck.
- Effekte: Kamera-Wackeln, Blitz und Verzerrung als Fullscreen-Shader; Schrei aus `jumpscare_sounds` auf eigenem Bus `Jumpscare` mit Limiter.
- Einstellungen „Jumpscare-Intensität“ (Voll / Reduziert) und „Lichtblitze aus“, gespeichert in den Einstellungen; Hinweis auf Blitzeffekte beim ersten Start.
- Test-Taste im Debug-Modus (F9), die den Jumpscare jederzeit auslöst.
- **Prüfung:** Der Jumpscare läuft beim Lauscher ohne Ruckler, auch auf dem Steam Deck; bei „Reduziert“ gibt es keinen Blitz und keine Verzerrung; danach erscheint die Run-Statistik.

---

## Asset-Regeln für die KI

- Keine Assets selbst aus dem Internet laden oder erfinden; Modelle, Texturen und Sounds liefert der Mensch.
- Jedes Asset, das ins Projekt kommt, wird in `res://art/LICENSES.md` eingetragen.
- Platzhalter klar benennen (`placeholder_*`) und im Code mit `# ASSET:` markieren, damit sie später gefunden und ersetzt werden.
- Niemand im Team animiert per Hand. Animationen kommen entweder fertig mit dem Modell (FBX/glTF mit gebackenen Clips, abgespielt über `AnimationTree`), aus einer Bibliothek (Mixamo/Meshy, nur für menschenähnliche Figuren) oder werden prozedural per IK erzeugt. Schlage nie eine Lösung vor, die Keyframe-Animation von Hand voraussetzt.
- Importierte Animationen über `AnimationTree` mit Zustandsautomat an die KI-Zustände des Aliens koppeln (Idle, Walk, Run, Attack, Search); fehlende Clips durch vorhandene mit anderer Geschwindigkeit ersetzen.
