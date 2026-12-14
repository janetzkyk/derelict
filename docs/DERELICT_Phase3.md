# DERELICT – Plan Phase 3: Inhalte

> **An die Coding-KI:** Diese Datei ergänzt `DERELICT_Spezifikation.md`, `DERELICT_Phase2.md` und `DERELICT_ArtDirection.md`. Es gelten alle Regeln aus Abschnitt 1 der Spezifikation (Arbeitsweise, Technik-Vorgaben, Begriffe) und die Art Direction. Bearbeite die Aufgaben P3-01 bis P3-26 einzeln und in der Reihenfolge der Abhängigkeiten. Eine Aufgabe ist erst fertig, wenn ihre Prüfung erfüllt ist und alle bestehenden Tests (`--test=all`, `--test=p2`, `--test=art`, `--test=restart`, `--test=menu`) grün bleiben. Alle Zahlen sind Startwerte und werden als `@export` bzw. in Resources einstellbar gemacht. **Phase 1 (Graubox) wird nicht verändert; bestehende Klassen, Signale, Autoloads und Felder werden nur ergänzt, nie umbenannt.**
>
> Stellen mit **„Vorschlag“** sind noch nicht vom Spieleautor bestätigt. Die Folgefragen F1–F8 sind beantwortet (Abschnitt „Entscheidungen zu den Folgefragen“).

Stand: 13.12.2026, nach den Entscheidungen des Spieleautors vom selben Tag (siehe „Feste Entscheidungen Phase 3“ und „Entscheidungen zu den Folgefragen“). Offen sind nur noch die mit „Vorschlag“ markierten Werte.

## Ziel

Phase 3 macht aus dem Vertical Slice das vollständige Spiel: ein prozedural zusammengesetztes Schiff mit allen 11 Sektionen auf mehreren Decks, drei Release-Aliens (Lauscher, Schatten, Brüter), alle 5 Fluchtwege, die volle Itemliste und die Lore. Am Ende ist das Spiel **feature-complete**; jede Kombination aus Alien und Fluchtweg ist getestet. Balancing, Performance-Feinschliff, Steam-Deck-Verifizierung, Steam-Seite und Demo bleiben Phase 4.

Phase 3 ist in **drei Teilphasen mit eigenem Gate** aufgeteilt. Eine Teilphase beginnt erst, wenn das Gate der vorigen erreicht ist (Roadmap-Regel: lieber nacharbeiten als Inhalt draufpacken).

| Teilphase | Inhalt | Aufgaben | Gate |
| --- | --- | --- | --- |
| **3a – Das Schiff** | Baukasten, Decks, Generator, Verteilung, Schiffssysteme, Gesundheit, HUD ohne Balken, Verstecke, alle 11 Sektionen, Schiffsplan, volle Rettungskapsel-Route | P3-01 bis P3-12 | Gate 3a |
| **3b – Die Jäger** | Alien-Pool, Retreat, Director v2, Spuren, Schatten, Brüter | P3-13 bis P3-17 | Gate 3b |
| **3c – Flucht und Geschichte** | restliche Items, Fluchtweg-System v2, 4 neue Fluchtwege, Lore, Kombinationstest | P3-18 bis P3-26 | Gate 3c = Gate Phase 3 |

## Voraussetzungen (offen aus Phase 2, bleiben in Phase 2)

Phase 3 beginnt erst, wenn das Gate von Phase 2 erreicht ist. Offen sind laut `INFO.md` noch:

- Funkspruch zum Einstieg (P2-04: Audio-Log mit Untertitel, erklärt Ziel und Steuerung).
- Steam-Deck-Messung (P2-15 / AP-10) auf echter Hardware, Tabelle in `docs/ART_GATE.md`.
- Screenshot-Test mit drei Personen (Art-Gate AP-10).
- Playtest-Gate P2-16: mindestens 5 fremde Tester, mindestens 3 fliehen in unter 30 Minuten, Angst im Schnitt ≥ 4.
- Linux-Build auf aktuellem Stand neu exportieren.
- Bekannte Wackel-Tests (P1-05 Navigation zeitbedingt, P1 „Search wählt zufällig“) stabilisieren, damit sie im großen Schiff nicht zu Fehlalarmen werden.

## Was aus Phase 2 schon da ist (nicht neu bauen)

| Bestand | Wo | Rolle in Phase 3 |
| --- | --- | --- |
| `RoomModule` mit Textkarte, Andockpunkten `door_*`/`vent_*`, `SpawnPoint` (ITEM, DOCUMENT, Tag) | `scenes/levels/modules/` | Grundlage aller neuen Module, wird um Deck und Varianten ergänzt |
| `dock_module()`, Drehen, Schließ-Prüfung | `scenes/levels/slice/slice_layout.gd` | wird vom `ShipGenerator` wiederverwendet (so in Phase 2 vorgesehen) |
| `PowerGrid` (Sektion bestromt ja/nein, `power_changed`) | Autoload | wird auf 11 Sektionen und Aufzüge erweitert |
| `Door` mit Strom, Handbetrieb, `required_item` | `scenes/interactables/door.gd` | wird um verkeilt/zugeschweißt ergänzt |
| `EscapeManager`, `EscapeRoute`, `EscapeStep` (inkl. READ_DOCUMENT, Halten, Laut-Bestätigung, Countdown) | `scenes/escape/`, `scripts/resources/` | wird für mehrere Routen gleichzeitig erweitert |
| Rettungskapsel (4 Schritte, Slice-Variante) | `resources/escapes/escape_pod.tres` | bekommt die volle Route (Startcode von der Brücke) |
| Director v1 (Spannung 0–100, Atempause, Besuch) | Autoload `Director` | wird Deck- und Alien-bewusst (v2) |
| Alien-Zustandsautomat (Patrol, Investigate, Hunt, Search; Retreat leer), Stuck-Erkennung | `scenes/enemies/alien/` | Retreat wird gebaut, Fähigkeiten kommen als Komponenten dazu |
| 8 Items (Taschenlampe, Batterie, Radio, Flasche, Medkit, Sicherung, Werkzeug, Keycard), Questtasche | `resources/items/` | bleiben, 9 kommen dazu (plus Anzüge) |
| 8 Dokumente, Archiv `user://archive.cfg` | `resources/lore/` | werden in die ca. 36 Dokumente übernommen bzw. umgeschrieben |
| Audio-Busse, Schritt-Untergründe, `Sfx`-Klangbank, Jumpscare, Post-FX, Qualitätsstufen, Menüs, Playtest-Log, `Net.is_authority()` | diverse | gelten unverändert auch für neue Inhalte |
| Slice-Karte und Graubox-Karte | `--map=slice`, `--map=graybox` | bleiben als feste Test- und Demo-Karten (Demo für Phase 4) |

## Umfang

- **Schiff:** alle 11 Sektionen der Spezifikation (Brücke, Engineering Bay, Reaktorkern, Medbay, Forschungslabor, Crew-Quartiere, Cargo Bay/Hangar, Hydroponik, Life Support, Rettungskapsel-Deck, Luftschleuse/EVA) plus Korridore und Wartungsschächte als Verbindungen. Je Sektion **3 Raum-Varianten**. Mehrere **echte Decks** mit Treppen/Leitern und Aufzügen. Feste Hauptachse (Brücke vorn, Engineering hinten, Hangar unten), alles reproduzierbar aus `run_seed`.
- **Aliens:** Lauscher (vorhanden, angepasst), Schatten, Brüter. Pro Run wird eines zufällig aus dem Pool gezogen; der Spieler erfährt nicht, welches.
- **Fluchtwege:** alle 5 – Rettungskapsel (volle Route), Shuttle, Notsignal und Kryoschlaf, Reaktor-Überlastung (eigene Notkapsel), Alien ins All (EVA-Außenbereich).
- **Items:** alle 15 aus Abschnitt 8 der Spezifikation, dazu Strahlenanzug und Raumanzug als Ausrüstung.
- **Gesundheit:** nur gegen Umweltgefahren (Strahlung, Hitze, Vakuum), angezeigt über Bildschirmränder. Das Alien tötet weiterhin sofort.
- **HUD:** Ausdauer und Batterie über Atmung und Bildschirmränder statt Balken. Herzschlag bleibt (Entscheidung Phase 2) nur im Spind.
- **Lore:** ca. 36 fertige Dokumente auf Deutsch und Englisch; Audio-Logs als Text mit Funk-Effekt, ohne Sprachaufnahmen.
- **Nicht in Phase 3:** Mimik und Koloss, Koop-Netzwerkcode, GodotSteam/Steam-Integration, Balancing über Grundwerte hinaus, Steam-Deck-Verifizierung, Steam-Seite, Demo, neues Lauscher-Modell mit 6 Beinen (Phase 4), Schwierigkeitsgrade.

## Feste Entscheidungen Phase 3 (Spieleautor, 13.12.2026)

| Thema | Entscheidung |
| --- | --- |
| Zuschnitt | Phase 3a / 3b / 3c mit eigenem Gate |
| Sektionen | alle 11 aus der Tabelle der Spezifikation |
| Raum-Varianten | 3 je Sektion |
| Stockwerke | echte Decks mit Aufzügen |
| Gesundheit | nur gegen Umweltgefahren, Anzeige über Bildschirmränder, Alien tötet sofort |
| Items | alle 15 |
| Alien ins All | kleiner EVA-Außenbereich am Rumpf mit Raumanzug |
| Reaktor-Überlastung | eigene Notkapsel am Reaktor, startet nur nach dem Auslösen (3 Min.) |
| Lauscher-Modell | 8-beinige Spinne bleibt, 6 Beine erst in Phase 4 |
| Ausdauer/Batterie | in Phase 3 auf Atmung und Bildschirmränder umstellen |
| Lore | ca. 36 Dokumente, fertig DE/EN, Audio-Logs nur als Text mit Funk-Effekt |
| Dokumente/Altlasten | eigener Plan `docs/DERELICT_Phase3.md`; Offenes aus Phase 2 bleibt dort; Slice-Karte bleibt Test-/Demo-Karte |
| Decks (F1) | 3 Decks: oben Brücke, Crew-Quartiere, Forschungslabor, Hydroponik; Mitte Medbay (Start), Life Support, Engineering, Reaktorkern; unten Cargo Bay/Hangar, Rettungskapsel-Deck, Luftschleuse/EVA |
| Deck-Wechsel der Aliens (F2) | alle Aliens über Treppenhäuser, der Schatten zusätzlich über Schächte und Leitern; Aufzüge nur der Spieler |
| Brüter-Drohnen (F3) | harmlos, kreischen bei Sichtkontakt (lauter Reiz, ruft den Brüter) |
| Anzüge (F4) | Strahlen- und Raumanzug: 20 % langsamer, lauterer Atem, kein Sprint |
| Fluchtwege und Questlog (F5) | alle 5 Fluchtwege sind ab Start spielbar; der Spieler wird nur über Hinweise in der Welt darauf aufmerksam (Dokumente, Terminals, Funksprüche, Zustand von Objekten). **Kein Questlog**, keine Schrittliste im HUD oder am Terminal |
| Life Support (F6) | Sektion 60 s abschotten, laut beim Schließen, Alien muss Umweg nehmen |
| Alien-Wahl (F7) | reiner Zufall aus dem Seed, Wiederholung erlaubt |
| Nummerierung (F8) | fortlaufend P3-01 bis P3-26 |

## Übersicht

| ID | Aufgabe | Hängt ab von |
| --- | --- | --- |
| **3a** | **Das Schiff** | |
| P3-01 | Baukasten-Kit, Trim-Sheets und Decal-Atlas | Gate Phase 2 |
| P3-02 | Decks, Treppen, Leitern und Aufzüge | Gate Phase 2 |
| P3-03 | ShipGenerator | P3-02 |
| P3-04 | Verteilung ohne Sackgassen | P3-03 |
| P3-05 | Türen und Strom v2 | P3-03 |
| P3-06 | Gesundheit und Umweltgefahren | Gate Phase 2 |
| P3-07 | Körper-Feedback statt Balken | P3-06 |
| P3-08 | Verstecke v2 | P3-01 |
| P3-09 | Sektionen I: Medbay, Engineering, Kapseldeck, Verbinder | P3-01, P3-03 |
| P3-10 | Sektionen II: Brücke, Reaktorkern, Forschungslabor, Crew-Quartiere | P3-09, P3-06 |
| P3-11 | Sektionen III: Hangar, Hydroponik, Life Support, Luftschleuse/EVA | P3-09, P3-06 |
| P3-12 | Schiffsplan-Terminal und volle Rettungskapsel-Route | P3-04, P3-05, P3-10 |
| | **Gate 3a** | P3-01 bis P3-12 |
| **3b** | **Die Jäger** | |
| P3-13 | Alien-Pool, AlienData v2, Fähigkeiten, Retreat | Gate 3a |
| P3-14 | Director v2 | P3-13 |
| P3-15 | Spuren und Erkennungszeichen, Lauscher auf dem neuen Schiff | P3-13 |
| P3-16 | Schatten (`shade`) | P3-13, P3-15 |
| P3-17 | Brüter (`brood`) und Drohnen | P3-13, P3-15 |
| | **Gate 3b** | P3-13 bis P3-17 |
| **3c** | **Flucht und Geschichte** | |
| P3-18 | Items I: Licht und Abwehr | Gate 3b |
| P3-19 | Items II: Info, Werkzeug, Notfall | Gate 3b |
| P3-20 | Fluchtweg-System v2 und Finale-Rahmen | Gate 3b |
| P3-21 | Fluchtweg Shuttle | P3-20 |
| P3-22 | Fluchtweg Notsignal und Kryoschlaf | P3-20 |
| P3-23 | Fluchtweg Reaktor-Überlastung | P3-20, P3-06 |
| P3-24 | Fluchtweg Alien ins All (EVA) | P3-20, P3-11 |
| P3-25 | Lore-Dokumente und Archiv v2 | P3-20 |
| P3-26 | Kombinationstests und Gate Phase 3 | alle |

Empfohlene Reihenfolge innerhalb der Teilphasen (Vorschlag): 3a: P3-02 → P3-03 → P3-01 (parallel möglich) → P3-05 → P3-04 → P3-06 → P3-07 → P3-08 → P3-09 → P3-10 → P3-11 → P3-12. 3b: P3-13 → P3-15 → P3-14 → P3-16 → P3-17. 3c: P3-20 → P3-18 → P3-19 → P3-21 → P3-22 → P3-23 → P3-24 → P3-25 → P3-26.

Hinweis zu Assets (wie in Phase 2 gehandhabt, Vorschlag): Die KI sucht CC0-Assets (Lizenz sofort in `assets/LICENSES.md` und `resources/credits/asset_credits.json`) oder baut eigene Mid-Poly-Meshes mit `scripts/art/proc_mesh.gd` + `tools/model_build.gd`. Platzhalter bleiben mit `# ASSET:` markiert. Nach jedem neuen Asset `tools/export_usage.gd` laufen lassen. Keine Keyframe-Animation von Hand (Asset-Regeln aus Phase 2 gelten weiter).

---

# Phase 3a – Das Schiff

## P3-01 Baukasten-Kit, Trim-Sheets und Decal-Atlas

- Kit nach Art Direction 2.3: ca. 25 Teile auf 2-m-Raster, Wandhöhe 3 m, Pivot an der Rasterecke am Boden (Wand gerade in 5 Ausführungen, Innen-/Außenecke, Wandende, Schott mit Rahmen und Blatt getrennt, 3 Bodenplatten, Bodenrand, 4 Rohrsegmente, Kabelkanal, Käfiglampe, Notlicht, Terminal-Nische).
- 3 Trim-Sheets (2048², Albedo/Normal/ORM) und 1 Decal-Atlas (2048²) in `art/trims/` bzw. `art/decals/` nach Art Direction 3.3; Sektions-Varianten nur durch Material- und Teiltausch (Medbay, Engineering, Kapseldeck plus neue Sätze für Brücke, Reaktor, Labor, Quartiere, Hangar, Hydroponik, Life Support, Luftschleuse).
- Neuer `KitBuilder`: setzt aus der Textkarte eines `RoomModule` automatisch Kit-Teile (Wände, Ecken, Schotten, Böden); Kollision, Navigation und Cutaway-Verhalten bleiben wie bisher (Cutaway-Shader `palette_surface_cut`, Schattenkopien).
- Kit-Teile werden mit `ArtCheck` gegen die Budgets geprüft; `--test=art` um Kit-Prüfungen erweitern.
- **Prüfung:** Ein Test-Modul wird vollständig aus Kit-Teilen gebaut; Kollision und Navmesh sind identisch zur prozeduralen Fassung; `--test=art` meldet keine neuen Budget-Verstöße; Texturspeicher je Sektion ≤ Budget der Art Direction 6.2.

## P3-02 Decks, Treppen, Leitern und Aufzüge

- Neue Resource `ShipDeck` (`id`, `index`, `height`, Liste der Sektionen) und Deck-Zugehörigkeit je `RoomModule` (`@export var deck: int`). Höhenabstand zwischen Decks als `@export` (Vorschlag: 4 m). Das Schiff hat 3 Decks.
- Verbindungen als `Interactable`-Module: **Treppenhaus** (begehbar, Navigation durchgehend), **Leiter** (nur Spieler und kletternde Aliens, Interaktion), **Aufzug** (braucht Strom, Fahrt 4 s, laut, Türen schließen). Navigation zwischen Decks über `NavigationLink3D`.
- Kamera, Sichtmaske und Cutaway zeigen nur das aktuelle Deck: höhere Decks werden ausgeblendet, tiefere abgedunkelt; Deck-Wechsel mit kurzem weichen Übergang.
- `StimulusBus`: Reize zwischen Decks werden pro Deckdecke gedämpft (neuer Faktor `deck_damping`, Vorschlag 0,35), Aufzugs- und Treppenschächte leiten Schall besser (Faktor 0,7).
- Alien-Wahrnehmung, Search und Director rechnen mit Deck-Abstand; der Spieler hört Aliens auf anderen Decks gedämpft (Low-Pass).
- Deck-Aufteilung (F1): **Deck 1 oben** Brücke, Crew-Quartiere, Forschungslabor, Hydroponik; **Deck 2 Mitte** Medbay (Start), Life Support, Engineering, Reaktorkern; **Deck 3 unten** Cargo Bay/Hangar, Rettungskapsel-Deck, Luftschleuse/EVA. Hauptachse je Deck: vorn Brücke bzw. Medbay, hinten Engineering/Reaktor.
- Deck-Wechsel (F2): Aliens nutzen Treppenhäuser (der Schatten zusätzlich Schächte und Leitern), **keine Aufzüge**. Der Aufzug ist damit eine schnelle, aber laute Fluchtmöglichkeit des Spielers.
- Pro Deck mindestens 2 Treppenhäuser an verschiedenen Enden (Vorschlag), damit es zwischen den Decks einen Rundweg gibt.
- **Prüfung:** Ein Test-Schiff mit 3 Decks: ein `NavigationAgent3D` erreicht jeden Raum jedes Decks über Treppen und Aufzug; Kamera zeigt nach jedem Wechsel nur das richtige Deck; ein Sprint auf Deck 2 wird auf Deck 1 gedämpft wahrgenommen (Debug-Overlay zeigt Deck-Faktor).

## P3-03 ShipGenerator

- `ship/generator/ship_generator.gd` (`ShipGenerator`): erzeugt aus `run_seed` einen Sektionsgraphen mit fester Hauptachse (Brücke vorn, Engineering und Reaktor hinten, Hangar auf dem untersten Deck), variabler Reihenfolge dazwischen, wählt je Sektion eine von 3 Varianten und setzt alles über `dock_module()` zusammen.
- Daten statt Code: `ShipBlueprint` (Resource) beschreibt Decks, Pflicht-Sektionen, erlaubte Nachbarschaften, Mindestzahl an Rundwegen und Schacht-Verbindungen; `SectionDefinition` (Resource) je Sektion mit Varianten (`PackedScene`), Deck, Strom beim Start.
- Garantien, sonst neuer Versuch mit abgeleitetem Seed: jede Sektion erreichbar, mindestens ein Rundweg pro Deck (Vorschlag: 2), Wartungsschächte verbinden mindestens 3 Sektionen pro Deck und bleiben für Alien-Navmesh gesperrt, keine Überlappung, Schließ-Prüfung (`check_closure`) aller Öffnungen.
- Navmesh je Deck nach dem Zusammensetzen backen (Bake-Regeln aus dem Stuck-Fix übernehmen: Höhe = Wandhöhe − 0,15 m, Maske World|Deko).
- Ladebildschirm: Generator läuft in Schritten über mehrere Frames (`build_in_steps`), Fortschritt im Ladebalken.
- Neue Startoption `--map=ship` (Standard für „Neuer Run“), `--map=slice` und `--map=graybox` bleiben.
- **Prüfung:** Gleicher Seed → identisches Schiff (Hash über Modul-IDs, Lage, Drehung); 1.000 Seeds hintereinander ohne Fehler und ohne ungültiges Schiff; Ladezeit auf dem Entwicklungsrechner < 10 s (Vorschlag), Steam-Deck-Wert misst der Spieleautor.

## P3-04 Verteilung ohne Sackgassen

- `SpawnPoint.Kind` ergänzen: `HIDING_SPOT`, `ESCAPE_PART`, `ALIEN_START` (bestehende Werte bleiben).
- Verteiler (`ContentDistributor`): legt Items, Dokumente, Fluchtweg-Teile und Keycards mit der Seed-RNG aus `RunState` ab. Regeln als Resource (`DistributionRules`): Mindestabstand von Fluchtweg-Teilen zum Startraum, Mindestzahl Batterien/Medkits pro Deck, Fluchtweg-Teile auf mindestens 2 Decks verteilt.
- **Keine Soft-Locks:** Simulierter Durchlauf über den Schlüssel-Graphen (Tür braucht Keycard X → Keycard X liegt nicht hinter dieser Tür; Brecheisen nicht hinter verkeilter Tür; Aufzug braucht Strom → Strom ist ohne Aufzug erreichbar). Jeder der 5 Fluchtwege muss in jedem Seed lösbar sein.
- Start-Inventar und Startraum (Kryo-Bucht der Medbay) wie in Phase 2.
- **Prüfung:** Für 1.000 Seeds ist jeder Fluchtweg per Graph-Prüfung lösbar; zwei Seeds ergeben unterschiedliche Verteilungen, derselbe Seed die gleiche.

## P3-05 Türen und Strom v2

- `PowerGrid` für alle 11 Sektionen plus Aufzüge; Startzustand je Sektion aus `SectionDefinition` (Vorschlag: 3–5 Sektionen beim Start stromlos, per Seed). Strom umleiten an Verteilerpulten in Engineering wie in Phase 2, zusätzlich Sicherungskästen je Sektion (Sicherung nötig, laut).
- Türtypen in `Door` ergänzen: **verkeilt** (Brecheisen, SOUND 0,6, dauert 2 s), **zugeschweißt** (vom Spieler mit Schweißbrenner, 4 s; blockiert Aliens ohne `breaks_doors`), **Keycard je Sektion** (`keycard_bridge`, `keycard_hangar`, `keycard_lab`, `keycard_reactor`; Vorschlag). Brecheisen und Schweißbrenner bekommen hier ihre Tür-Funktion als `ItemData`; ihre übrigen Funktionen folgen in P3-18/19.
- Life Support (F6): Am Life-Support-Pult lässt sich eine Sektion für 60 s abschotten. Alle Schotten der Sektion schließen sich laut (SOUND 0,7), das Alien kommt in der Zeit nicht hinein oder hinaus und muss einen Umweg nehmen. Danach Abklingzeit (Vorschlag 120 s). Braucht Strom im Life Support.
- **Prüfung:** Jede Tür-Art lässt sich nur mit dem passenden Item öffnen bzw. schließen und sendet ihren Lärmwert; stromlose Sektion = nur Notlicht, Aufzug fährt nicht; eine abgeschottete Sektion ist für das Alien 60 s gesperrt (Navigation weicht aus); Debug-Overlay zeigt Strom und Türzustand je Sektion.

## P3-06 Gesundheit und Umweltgefahren

- Neue Komponente `HealthComponent` am Spieler (0–100, Regeneration aus, Heilung nur per Medkit; Medkit stillt weiterhin auch Erschöpfung). Das Alien tötet weiterhin sofort und unabhängig von der Gesundheit; Gesundheit 0 durch Umwelt = Tod mit eigener Todesursache in der Run-Statistik (kein Jumpscare, sondern kurze Abblende; Vorschlag).
- Gefahrenzonen als `Area3D` mit Resource `HazardData` (Art, Schaden pro Sekunde, Schutz-Item): **Strahlung** (Reaktorkern; Schutz: Strahlenanzug), **Hitze** (Engineering-Bereiche; kein Schutz, nur meiden), **Vakuum/Kälte** (EVA außen; Schutz: Raumanzug mit Sauerstoff).
- Ausrüstung Strahlenanzug und Raumanzug als `ItemData` mit neuem Feld `equip_slot` (Körper statt Schnellslot). Nachteile der Anzüge (F4): 20 % langsamer, lauterer Atem (Atemreiz ×2, Vorschlag), kein Sprint.
- Geigerzähler-Klicken im Reaktor als Hörhinweis (Bus SFX).
- **Prüfung:** Ohne Anzug sinkt die Gesundheit in der Strahlungszone mit der eingestellten Rate, mit Anzug nicht; im Anzug ist der Spieler 20 % langsamer und kann nicht sprinten; Medkit heilt; Tod durch Umwelt erscheint korrekt in der Run-Statistik und im Playtest-CSV.

## P3-07 Körper-Feedback statt Balken

- Ausdauer- und Batteriebalken im HUD entfallen (Balken bleiben nur im Debug-Overlay F3).
- **Ausdauer:** Atem des Spielers wird mit sinkender Ausdauer schneller und lauter (bestehendes Keuchen aus `ProximityAudio` erweitern), Bildschirmränder ziehen sich bei Erschöpfung leicht zusammen (Vignette über `PostFx`).
- **Batterie:** Taschenlampe flackert und wird gelblicher unter 20 %, kurzes Aufleuchten des Batteriestands nur beim Einschalten bzw. Slotwechsel (vorhandene Einblendung), Klickgeräusch beim Ausfall.
- **Gesundheit:** Bildschirmränder dunkelrot/entsättigt nach Schadensstärke, pulsierend in der Gefahrenzone.
- Herzschlag bleibt nur im Spind (Entscheidung Phase 2). Alle Effekte respektieren „Lichtblitze aus“, Vignette-Regler und Kamera-Wackeln; zusätzliche Barrierefreiheits-Option „Werte als Zahl anzeigen“ (Vorschlag).
- **Prüfung:** Ohne Balken sind Ausdauer (leer/halb/voll), Batterie (leer/schwach) und Gesundheit in Testläufen von 3 Personen richtig benannt worden; automatische Tests prüfen, dass Vignette/Atem den Werten folgen.

## P3-08 Verstecke v2

- `HidingSpot` um Arten ergänzen: Spind (vorhanden), **unter dem Bett** (Crew-Quartiere, Medbay), **Kiste** (Cargo/Hangar), **Kryo-Röhre** (Medbay, Labor). Jede Art mit eigener Kameraansicht (Spind-Ansicht als Vorbild) und eigenem Atem-/Lärmwert.
- `HidingSpotData` (Resource): wirksam gegen welche Sinne (Gehör, Sicht, Geruch). Vorschlag: Spind gegen Gehör und Sicht, Kryo-Röhre zusätzlich gegen Geruch, Bett nur gegen Sicht, Kiste gegen alles, aber laut beim Einsteigen.
- Search-Zustand prüft Verstecke abhängig von den Sinnen des Aliens.
- **Prüfung:** Jede Versteckart funktioniert mit Maus/Tastatur und Controller; Test zeigt, dass ein Alien ein für seinen Sinn unwirksames Versteck in Search häufiger findet als ein wirksames.

## P3-09 Sektionen I: Medbay, Engineering, Kapseldeck, Verbinder

- Bestehende Slice-Module auf den Kit umstellen und je 3 Varianten bauen (Medbay mit Kryo-Bucht als Startraum in allen Varianten).
- Verbinder-Module: Korridore (gerade, Ecke, T, Kreuzung, je 2 Längen), Wartungsschächte (gerade, Ecke, Übergang zu Leiter), Treppenhaus, Aufzugsschacht, Leiterschacht.
- Jede Sektion: mindestens 4 Verstecke, Spawnpunkte für Items/Dokumente/Fluchtweg-Teile, Raumhall (`Area3D`), Ambience, Schritt-Untergrund (`FootstepSurfaceMap`), Sektionscode am Boden.
- **Prüfung:** Jede Variante besteht die Modul-Prüfung (Andockpunkte zeigen nach außen, Schließ-Prüfung, Navmesh ohne Löcher); `--bench` pro Variante unter Budget (Draw Calls, Dreiecke).

## P3-10 Sektionen II: Brücke, Reaktorkern, Forschungslabor, Crew-Quartiere

- Je 3 Varianten nach Spezifikation Abschnitt 5 und Art Direction:
  - **Brücke:** oft verschlossen (Keycard), Startcode-Terminal, Notsignal-Konsole, Schiffsplan.
  - **Reaktorkern:** Strahlungszonen, Brennstab-Kammer, Selbstzerstörungs-Pult, Platz für die Reaktor-Notkapsel.
  - **Forschungslabor:** Herkunft des Aliens (Proben, Käfige), viele Alien-Dokumente, Kryo-Röhren als Verstecke.
  - **Crew-Quartiere:** viele Verstecke (Spinde, Betten), Radios, Batterien, Tagebücher.
- **Prüfung:** wie P3-09, zusätzlich: Strahlungszonen im Reaktor stimmen mit dem Debug-Overlay überein.

## P3-11 Sektionen III: Hangar, Hydroponik, Life Support, Luftschleuse/EVA

- Je 3 Varianten:
  - **Cargo Bay/Hangar:** groß, offen, wenige Verstecke (Kisten), Shuttle-Andockplatz, Hangartor (Keycard).
  - **Hydroponik:** dichte Vegetation als Sichtschutz (blockiert Sicht-Aliens, nicht Gehör), Nebel (`FogVolume`), Wasser-Untergrund (Schritte lauter).
  - **Life Support:** Filter, Ventile, Lüftungssteuerung (P3-05).
  - **Luftschleuse/EVA:** Schleusenkammer mit Innen-/Außentür, Raumanzug-Spind, Fenster; dazu der **EVA-Außenbereich** am Rumpf als eigenes Modul (Vakuum-Zone, Magnetstiefel-Tempo, kein Schall außer Körperschall; Außenschalter der Schleuse).
- Pflanzen und Außenrumpf als Mid-Poly-Assets nach Art Direction; Vegetation wird bei Sichtkegel und Cutaway mitgeschnitten.
- **Prüfung:** wie P3-09; zusätzlich: Hydroponik-Vegetation verdeckt im Sicht-Test den Spieler; im EVA-Bereich sinkt ohne Anzug sofort die Gesundheit.

## P3-12 Schiffsplan-Terminal und volle Rettungskapsel-Route

- **Schiffsplan-Terminal** (Brücke und ein Terminal pro Deck): zeigt den Plan des aktuellen Schiffs nach Decks, besuchte Räume hell, unbekannte als Umriss, Sektionsnamen und Statusmeldungen des Schiffs (z. B. „POD DECK: NO POWER“, „HANGAR: DOCKING CLAMPS LOCKED“). **Keine Fluchtweg-Schrittliste** (F5). Bedienung mit Controller, pausiert das Spiel nicht.
- **Kein Questlog (F5):** Das Ziel-Panel im HUD entfällt auf der Schiffs-Karte (Slice-Karte: Vorschlag ebenfalls entfernen, damit die Demo zum fertigen Spiel passt). Wo der Spieler steht, zeigt nur die Welt: Status-Lampen und Bildschirme an Kapsel, Pulten und Konsolen (Bernstein = bereit/benutzbar, Rot = Fehler), Dokumente und Funkspruch-Hinweise.
- Die Spezifikations-Regel „Fortschritt eines entdeckten Fluchtwegs ist am Schiffsplan-Terminal sichtbar“ wird damit ersetzt (siehe P3-20).
- **Rettungskapsel voll** (Spezifikation 7): Strom ins Kapseldeck leiten, Startcode **von der Brücke** holen, Kapsel reparieren (Sicherung + Werkzeug), Start (60 s, laut). Neue Datei `resources/escapes/escape_pod_full.tres`; die Slice-Fassung `escape_pod.tres` bleibt für die Slice-Karte.
- **Prüfung = Teil von Gate 3a:** Auf 20 festen Test-Seeds ist die Rettungskapsel von Anfang bis Ende per automatischem Bot-Lauf (Teleport-Bot mit echten Interaktionen, Vorschlag) abschließbar; jeder erfüllte Schritt ist am betroffenen Objekt in der Welt erkennbar (Status-Lampe/Bildschirm), ohne HUD-Ziel.

## Gate 3a

- 1.000 Seeds: Generator, Verteilung und Soft-Lock-Prüfung fehlerfrei (automatisch, `--test=p3a`).
- Ein Run mit Lauscher und Rettungskapsel auf einem generierten Schiff ist von Start bis Flucht spielbar; mindestens 3 Tester schaffen das in 20–45 Minuten (Spezifikation: Runlänge).
- Orientierung im Fragebogen im Schnitt ≥ 3,5 von 5 (Vorschlag; mehrere Decks sind das größte Risiko).
- Steam-Deck-Messung (Stufe Niedrig) je Sektion ≥ 40 FPS; misst der Spieleautor.

---

# Phase 3b – Die Jäger

## P3-13 Alien-Pool, AlienData v2, Fähigkeiten, Retreat

- `RunState` zieht das Alien aus einem Pool (`resources/aliens/alien_pool.tres`, Gewichte je Alien) mit der Seed-RNG; Startposition über `SpawnPoint` `ALIEN_START` weit weg vom Spieler. Debug-Startoption `--alien=listener|shade|brood`. Reiner Zufall aus dem Seed, dasselbe Alien darf mehrmals hintereinander kommen (F7).
- `AlienData` ergänzen (nur neue Felder): `climbs_ladders`, `uses_elevators`, `retreat_duration`, `post_retreat_aggression` (Tempo-/Hörfaktor danach), `abilities: Array[AlienAbility]`, `trace_scene` (Spuren), `model_scene`, `jumpscare_scene`.
- `AlienAbility` (Resource + Node-Logik): Fähigkeiten als Komponenten statt Sonderskripte, z. B. `LightKillerAbility`, `VentTravelAbility`, `NestLayerAbility`, `ScentTrackerAbility`.
- `Stimulus.Type` am Ende um `SCENT` ergänzen (bestehende Werte bleiben in der Reihenfolge). Der Spieler hinterlässt eine Geruchsspur (Punkte alle 1 m, verfallen nach Vorschlag 60 s; im Spind/Kryo-Röhre keine).
- **Retreat-Zustand** bauen: ausgelöst durch `repelled_by`-Reize über einer Schwelle (Schatten: helles Licht; Brüter: Feuer); Alien flieht zum entferntesten erreichbaren Punkt außerhalb der Sichtlinie, bleibt `retreat_duration` weg, danach erhöhte Aggressivität für eine Zeit. Der Lauscher hat keinen Retreat.
- **Prüfung:** Seed bestimmt das Alien reproduzierbar; Retreat wird nur durch die passenden Reize ausgelöst und endet nach der eingestellten Zeit; alle P1/P2-Tests mit dem Lauscher bleiben grün.

## P3-14 Director v2

- Deck- und Sektions-bewusst: Hinweise nennen ein Zielgebiet (Sektion oder Raum, nie die Position), auch auf anderen Decks; das Alien nutzt dafür Treppen bzw. Aufzüge.
- Profile je Alien (`DirectorProfile`-Resource): Schwellen und Haltezeiten, z. B. Brüter seltener Besuch, Schatten nutzt Atempausen zum Lampenlöschen.
- Run-Verlauf: Erwachen (0–3 Min.) ohne Besuch, Finale eines Fluchtwegs = garantierte Hetzjagd (Director schickt das Alien zum Finale-Ort, Atempause aus).
- Werte und Phase im Debug-Overlay; Auswertung im Playtest-CSV (Zeit je Director-Phase).
- **Prüfung:** Ein Spieler, der sich nur versteckt, bekommt auch auf einem anderen Deck nach spätestens 2 Minuten Besuch; während eines Finales gibt es keine Atempause; Erwachensphase ohne Besuch.

## P3-15 Spuren und Erkennungszeichen, Lauscher auf dem neuen Schiff

- Gemeinsames Spuren-System (`AlienTraceEmitter`): Decals aus dem Decal-Atlas, Umgebungseffekte, Geräusche; begrenzte Anzahl (Pooling).
- Erkennungszeichen nach Spezifikation 6: Lauscher = Klickgeräusche, Kratzspuren an Schotten; Schatten = Lampen flackern und erlöschen; Brüter = Schleimspuren, Nester.
- Lauscher an das neue Schiff anpassen: Leitern nein, Aufzüge (siehe F2), Hören über Decks (P3-02), Director v2.
- Lauscher-spezifische Dokumente und Spuren liegen nur aus, wenn der Lauscher gezogen wurde.
- **Prüfung:** Für jedes Alien erscheinen nur seine eigenen Spuren; Spuren-Anzahl bleibt nach 30 Minuten unter dem Limit (kein Speicherwachstum).

## P3-16 Schatten (`shade`)

- `shade.tres`: gute Sicht im Dunkeln (`needs_light_to_see = false`), Gehör mittel, `can_use_vents = true` (Wartungsschächte sind gegen ihn **nicht** sicher), Licht-Schwäche: Leuchtfackel und Kamerablitz lösen Retreat aus; bestromte Sektionen mit Licht meidet er (Pfadkosten).
- Fähigkeit `LightKillerAbility`: Lampen in seiner Nähe flackern und gehen aus (nicht bei „Lichtblitze aus“ flackern, nur ausgehen); Taschenlampenstrahl lockt ihn.
- Modell nach Art Direction 4.2 (schmal, 2,4–2,6 m, überlange Arme, matt-schwarz, Augenreflex per Emissionsmaske), Animation aus einer Bibliothek über Retargeting (wie beim Spieler: `SkeletonProfileHumanoid`), Wiedergabe 0,8× mit plötzlichen schnellen Schritten. Budget 15–25k Dreiecke.
- Jumpscare: erst nur Augen, dann schlagartig das Gesicht im Lampenlicht; bei „Lichtblitze aus“ nur harter Schnitt.
- **Prüfung:** Schatten sieht den Spieler im Dunkeln ab der eingestellten Reichweite, kommt durch Schächte, flieht vor Fackel/Blitz; Lampen erlöschen in seiner Nähe; Jumpscare läuft ohne Ruckler.

## P3-17 Brüter (`brood`) und Drohnen

- `brood.tres`: Geruch mittel (folgt `SCENT`-Spur), langsam, Gehör schwach, keine Schächte; Feuer (Schweißbrenner-Flamme) löst Retreat aus.
- Fähigkeit `NestLayerAbility`: legt Nester an Wänden (pulsierend per Vertex-Shader, keine Keyframes), maximale Zahl je Run (Vorschlag 6); aus Nestern schlüpfen Drohnen. Drohnen (F3) sind harmlos: Sie krabbeln umher, fliehen vor Licht und kreischen bei Sichtkontakt zum Spieler (SOUND 0,8 an ihrer Position, Vorschlag), das ruft den Brüter. Drohnen lassen sich mit der Taschenlampe vertreiben, nicht töten (Vorschlag). Feuer zerstört Nester.
- Schleimspur als glänzende Decals, die im Lampenlicht aufleuchten.
- Modell nach Art Direction 4.3 prozedural animiert (Körper wellenförmig per Shader/Knochenkette, Tentakel per IK wie die Lauscher-Beine); Drohnen nutzen den vorhandenen `SpiderLegIK` mit 6 Beinen, 30 cm.
- Jumpscare: Tentakel schließen sich von den Bildrändern, Öffnung kommt frontal, Schleim-Overlay.
- **Prüfung:** Brüter folgt einer Geruchsspur, verliert sie im Kryo-Versteck; Nester entstehen, Drohnen schlüpfen und kreischen bei Sichtkontakt (Brüter wechselt zu Investigate), Feuer zerstört ein Nest; Leistungsgrenze: 6 Nester + Drohnen ohne FPS-Einbruch unter Budget.

## Gate 3b

- Jedes der 3 Aliens ist mit der Rettungskapsel von Start bis Flucht spielbar (automatischer Bot-Lauf je Alien auf 10 Seeds).
- Erkennbarkeit: mindestens 5 Tester; mindestens 3 von 5 nennen nach dem Run das richtige Alien bzw. seine Schwäche, ohne dass es ihnen gesagt wurde (Design-Säule 2; Vorschlag).
- Angst im Fragebogen je Alien im Schnitt ≥ 4.

---

# Phase 3c – Flucht und Geschichte

## P3-18 Items I: Licht und Abwehr

- **Leuchtfackel:** 30 s helles Licht, werfbar (Bogen wie Flasche), LIGHT-Reiz; vertreibt Schatten, lockt Sicht-Aliens.
- **Kamera mit Blitz:** Blitz blendet (Retreat beim Schatten), Foto eines Alien-Merkmals oder einer Spur schaltet ein Alien-Dokument frei; Ladungen über Batterie. Respektiert „Lichtblitze aus“ (Blitz nur als kurzes Aufhellen ohne Weißbild).
- **Feuerlöscher:** Nebelwolke (blockiert Sicht 6 s), Kältestoß (wirkt in Phase 3 nur als Ablenkung; Lähmung der Mimik später).
- **Schweißbrenner:** Tür zuschweißen (P3-05), kurze Flamme zerstört Brüter-Nester und löst beim Brüter Retreat aus; Gas-Ladungen.
- Beidhändige Items (`two_handed = true`, Taschenlampe dann aus): Vorschlag Feuerlöscher und Schweißbrenner.
- **Prüfung:** Jedes Item lässt sich mit Maus/Tastatur und Controller aufheben, benutzen, werfen/ablegen; Lärmwert kommt im `StimulusBus` an; Wirkung je Alien wie in Spezifikation 8.

## P3-19 Items II: Info, Werkzeug, Notfall

- **Bewegungsmelder:** ablegbar, Ping bei Bewegung im Umkreis (Vorschlag 10 m) als Richtungsanzeige am Bildschirmrand.
- **Wärmescanner:** zeigt Wärmequellen durch Wände für 5 s (Alien, Maschinen, Spieler); enttarnt in Phase 3 nichts, ist aber gegen alle 3 Aliens Info-Werkzeug.
- **Brecheisen:** zusätzlich Kisten aufbrechen (laut); Tür-Funktion aus P3-05.
- **Adrenalin:** 8 s Sprint ohne Ausdauer, danach Erschöpfung.
- **Sedativum:** 30 s leiseres Atmen im Versteck (Atemreiz × 0,3).
- **Keycards je Sektion** (aus P3-05) mit eigenen Symbolen in der Quest-Tasche.
- **Prüfung:** wie P3-18; Bewegungsmelder und Wärmescanner zeigen das Alien zuverlässig im Test-Level.

## P3-20 Fluchtweg-System v2 und Finale-Rahmen

- `EscapeManager` verwaltet alle 5 Routen gleichzeitig; alle sind ab Start spielbar (F5), Teile dürfen überlappen (z. B. Brücken-Keycard).
- **Hinweise statt Questlog (F5):** Jede Route hat ein `EscapeHintSet` (Resource): mindestens 3 voneinander unabhängige Hinweise in der Welt, die auf die Route aufmerksam machen, z. B. Fluchtweg-Dokument, Statusmeldung am Schiffsplan-Terminal, Beschriftung/Schild am Objekt, automatischer Funkspruch beim Betreten der Sektion (Text mit Funk-Effekt). Mindestens ein Hinweis je Route liegt auf dem Startdeck (Verteilung P3-04).
- Fortschritt wird nur diegetisch angezeigt: Objekte wechseln sichtbar ihren Zustand (Status-Lampe, Bildschirmtext, Geräusch). Kein HUD-Ziel, keine Schrittliste, kein Häkchen.
- Interaktionshinweis am Objekt bleibt („E – Kapsel reparieren“), fehlt ein Teil, sagt er nur, was fehlt („Sicherung fehlt“), nicht wo es liegt.
- `EscapeStep.Condition` ergänzen (am Ende): `ITEM_PLACED` (Item an Ort ablegen, z. B. Köder), `ALIEN_IN_AREA` (Alien in einer Zone), `PLAYER_IN_AREA` (z. B. außen am Rumpf), `EQUIPPED` (Anzug an).
- Finale-Rahmen (`EscapeFinale`): einheitlicher Ablauf für die laute Schlusssequenz (Bestätigung „Das wird laut. Fortfahren?“, Alarm, Director-Hetzjagd, Countdown-Anzeige in der Welt, Abschluss-Sequenz, Sieg-Bildschirm mit Fluchtweg-Name).
- Run-Statistik und Playtest-CSV um Fluchtweg-ID, Alien-ID und Todesursache erweitern.
- **Prüfung:** Zwei Routen lassen sich parallel bis kurz vor dem Ende bringen; jede Route ist nur in gültiger Reihenfolge abschließbar; für jede Route liegen auf 1.000 Seeds mindestens 3 Hinweise erreichbar aus, einer davon auf dem Startdeck; im HUD gibt es keine Ziel-Anzeige.

## P3-21 Fluchtweg Shuttle (`shuttle`)

- Schritte: Treibstoff finden und am Hangar tanken (zwei Kanister, je 6 s halten, laut), Hangartor-Keycard, Andockklammern in Engineering lösen (laut), Start (Finale, Vorschlag 45 s Startsequenz im Hangar).
- Risiko hoch: Hangar offen, wenige Verstecke.
- Hinweise (F5): Shuttle-Dokument, Terminal-Meldung „HANGAR: DOCKING CLAMPS LOCKED“, Tankanzeige am Shuttle.
- **Prüfung:** Route per Bot-Lauf auf 10 Seeds abschließbar; jeder Schritt ist am Objekt in der Welt erkennbar.

## P3-22 Fluchtweg Notsignal und Kryoschlaf (`cryo_signal`)

- Schritte: Antenne reparieren (Life Support oder Außenrumpf-Zugang innen, Werkzeug), Notsignal von der Brücke senden, Kryo-Kapsel in der Medbay sichern (Strom + Sicherung), einfrieren (Finale: Kapsel schließt sich 30 s, Alien darf nicht in der Nähe sein; Vorschlag).
- Risiko niedrig, leise Route.
- Hinweise (F5, Vorschlag): Crew-Dokument über die defekte Antenne, Terminal-Meldung „COMMS: ANTENNA OFFLINE“, Kryo-Kapsel in der Medbay mit Bernstein-Lampe „READY FOR LONG SLEEP“.
- **Prüfung:** wie P3-21.

## P3-23 Fluchtweg Reaktor-Überlastung (`reactor`)

- Schritte: Strahlenanzug finden und anziehen, Brennstäbe entfernen (Strahlungszone), Selbstzerstörung auslösen, in 3 Minuten zur **Reaktor-Notkapsel** (eigene Kapsel nahe dem Reaktor, startet nur nach dem Auslösen).
- Countdown schiffsweit hörbar und sichtbar (rotes Notlicht überall), Director-Hetzjagd.
- Hinweise (F5, Vorschlag): Sicherheitsprotokoll-Dokument zur Selbstzerstörung, Schild „EMERGENCY POD – REACTOR CREW ONLY“ an der Notkapsel, Strahlenwarnung am Reaktor-Terminal.
- **Prüfung:** wie P3-21; Notkapsel ist vor dem Auslösen nicht startbar; Tod bei Ablauf des Countdowns.

## P3-24 Fluchtweg Alien ins All (`airlock_kill`)

- Schritte: Raumanzug anlegen, Köder (Radio oder anderer Lärmköder) in die Luftschleuse legen, Alien hineinlocken (`ALIEN_IN_AREA`), Innentür schließen, über den EVA-Außenbereich zum Außenschalter und Schleuse öffnen. **Vernichtet das Alien** (`destroys_alien = true`), danach ist der Run gewonnen (Vorschlag: Sieg sofort, kein weiterer Weg nötig).
- Hinweise (F5, Vorschlag): Dokument eines Crewmitglieds, das genau diesen Plan hatte, Schild „EVA – SUIT REQUIRED“, Fenster der Schleuse mit Blick auf den Außenschalter.
- Wirkt gegen Lauscher und Schatten gut; beim Brüter möglich, aber schwerer (Geruch statt Gehör).
- **Prüfung:** wie P3-21; das Alien wird nur vernichtet, wenn es beim Öffnen in der Schleuse ist.

## P3-25 Lore-Dokumente und Archiv v2

- Ca. 36 Dokumente, fertig auf Deutsch und Englisch (Übersetzungsdateien), je höchstens 3–5 Sätze:
  - 8 Story (roter Faden: Biotechnica, Außenposten, Ausbruch, Spieler im Kryoschlaf),
  - 12 Alien (je 4 pro Alien, verraten indirekt Sinne und Schwäche; liegen nur aus, wenn das Alien gezogen wurde),
  - 10 Fluchtweg (je 2 pro Route: Codes, Reparaturhinweise, Teile),
  - 6 Crew-Schicksal.
- Bestehende 8 Dokumente werden übernommen bzw. angepasst (Startcode wandert auf die Brücke).
- Audio-Logs: Text mit Funk-Effekt (Rauschen, Untertitel-Einblendung, kein Sprecher).
- Archiv v2 im Hauptmenü: Filter nach Typ, Fortschritt „x von 36“, Alien-Dokumente erst nach Fund sichtbar.
- Ton: Biotechnica stellt die Fracht über die Crew; keine echten Marken.
- **Prüfung:** Alle Texte vorhanden in DE und EN, keine Platzhalter; jedes Dokument ist auf mindestens einem Spawnpunkt erreichbar; Archiv bleibt nach Tod und Neustart erhalten.

## P3-26 Kombinationstests und Gate Phase 3

- Automatische Matrix `--test=p3`: 3 Aliens × 5 Fluchtwege = 15 Bot-Läufe auf je 5 Seeds (ohne Tod durch das Alien, Alien aktiv), dazu Generator-Langlauf (1.000 Seeds) und Stuck-Langlauf je Alien (8 Seeds × 10 Min.).
- Manuelle Test-Matrix (Tabelle in `docs/PHASE3_TESTMATRIX.md`): jede der 15 Kombinationen mindestens einmal von einem Menschen gespielt, Ergebnis und Auffälligkeiten.
- Bestehende Tests bleiben grün, Art-Check ohne neue Verstöße, Exportfilter aktualisiert.
- Hinweis-Test: Mindestens 5 Tester; jeder Fluchtweg wird von mindestens 2 Testern ohne Hilfe von außen entdeckt (Vorschlag).
- **Prüfung = Gate Phase 3:** feature-complete nach Umfang; alle 15 Kombinationen automatisch und manuell getestet; keine bekannten Blocker (Soft-Lock, Absturz, Alien bleibt dauerhaft hängen).

---

## Entscheidungen zu den Folgefragen (Spieleautor, 13.12.2026)

| Nr. | Frage | Entscheidung | Betrifft |
| --- | --- | --- | --- |
| F1 | Decks | 3 Decks: oben Brücke, Crew-Quartiere, Forschungslabor, Hydroponik; Mitte Medbay, Life Support, Engineering, Reaktorkern; unten Hangar, Rettungskapsel-Deck, Luftschleuse/EVA | P3-02, P3-03 |
| F2 | Deck-Wechsel der Aliens | Treppenhäuser (Schatten auch Schächte/Leitern), Aufzüge nur der Spieler | P3-02, P3-13 |
| F3 | Brüter-Drohnen | harmlos, kreischen bei Sichtkontakt und rufen so den Brüter | P3-17 |
| F4 | Anzüge | 20 % langsamer, lauterer Atem, kein Sprint | P3-06 |
| F5 | Fluchtwege entdecken | alle Fluchtwege ab Start spielbar, Aufmerksamkeit nur über Hinweise in der Welt; **kein Questlog** (auch das bisherige Ziel-Panel entfällt) | P3-12, P3-20 bis P3-25 |
| F6 | Life Support | Sektion 60 s abschotten, laut | P3-05 |
| F7 | Alien-Wiederholung | reiner Zufall aus dem Seed | P3-13 |
| F8 | Nummerierung | fortlaufend P3-01 bis P3-26 | ganzes Dokument |

Änderung gegenüber der Spezifikation (Abschnitt 7, Regeln): „Fortschritt eines entdeckten Fluchtwegs ist am Schiffsplan-Terminal sichtbar“ gilt ab Phase 3 nicht mehr. Stattdessen zeigt nur der Zustand der Objekte in der Welt den Fortschritt.

## Neue Tests und Startoptionen (Übersicht)

| Befehl | Prüft |
| --- | --- |
| `-- --test=p3a` | Generator (Determinismus, 1.000 Seeds), Decks, Verteilung/Soft-Lock, Türen/Strom, Gesundheit, Verstecke, Module |
| `-- --test=p3b` | Alien-Pool, Retreat, Director v2, Spuren, Schatten, Brüter |
| `-- --test=p3` | alles aus p3a/p3b plus Items, Fluchtwege, Lore, 15er-Matrix |
| `-- --map=ship --seed=N --alien=ID` | Run auf generiertem Schiff mit festem Seed und Alien |
| `-- --test=stuck --seed=N --alien=ID` | Stuck-Langlauf je Alien |

## Speicherdateien Phase 3 (Ergänzungen)

- `user://archive.cfg`: wie bisher, mehr Dokument-IDs.
- `user://settings.cfg`: zusätzlich „Werte als Zahl anzeigen“ (falls angenommen, P3-07).
- `user://playtest/runs.csv`: zusätzlich Alien-ID, Fluchtweg-ID, Todesursache, Deck-Wechsel, Zeit je Director-Phase.
