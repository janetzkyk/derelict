# Art-Gate (AP-10)

Prüfung nach `DERELICT_ArtDirection.md`, Abschnitt 8, AP-10. Zwei Teile: Messung auf dem
Steam Deck und Screenshot-Test mit drei Personen. Beides geht nur auf echter Hardware bzw.
mit echten Menschen; dieses Dokument ist die Anleitung und das Protokoll.

## 1. Steam-Deck-Messung (Stufe Niedrig)

1. `build/DERELICT_Linux/DERELICT.x86_64` (nach `LINUX_ZUSAMMENSETZEN.bat`) auf das Deck kopieren, als Nicht-Steam-Spiel hinzufügen.
2. Startoptionen: `-- --bench --quality=low`
3. Das Spiel besucht jeden Raum, dreht sich einmal (8 s) und schreibt pro Raum:
   Durchschnitts-FPS, langsamstes Bild, **höchste Draw Calls** und **höchste Dreiecke pro Bild**.
   Ergebnis: Konsole und `~/.local/share/godot/app_userdata/DERELICT/playtest/bench.csv`.
4. Ziele (Art Direction 6.1/6.4, als Budgets in `resources/quality/quality_low.tres`):
   - mindestens **40 FPS** in jedem Raum (40-Hz-Modus),
   - höchstens **1.000 Draw Calls** und **250.000 Dreiecke** pro Bild,
   - höchstens 3 schattenwerfende Lichter (Taschenlampe + 2), bis 12 Lichter ohne Schatten pro Raum.

| Raum | FPS | langsamstes Bild (ms) | Draw Calls | Dreiecke | OK? |
| --- | --- | --- | --- | --- | --- |
| Kryo-Bucht | | | | | |
| Behandlung | | | | | |
| Medizinlager | | | | | |
| Büro | | | | | |
| Korridor A | | | | | |
| Crew | | | | | |
| Engineering | | | | | |
| Korridor B | | | | | |
| Korridor B Nord | | | | | |
| Lager B | | | | | |
| Kapseldeck | | | | | |

Die Werte aus dem Container (Software-Rendering ohne Grafikkarte) sind für FPS nicht
aussagekräftig; Draw Calls und Dreiecke hängen nicht von der GPU ab und dienen als Vorab-Wert.
Vorab-Wert aus dem Container (Stufe Niedrig, 1280×800, 11. Dezember 2026): höchstens **172 Draw Calls**
(Büro) und **59.573 Dreiecke** (Korridor A) pro Bild, also weit unter 1.000 bzw. 250.000.

## 2. Screenshot-Test mit drei Testpersonen

Material: `docs/art_pass/` (Stufe Niedrig, 1280×800, neue Optik).

| Datei | Inhalt |
| --- | --- |
| `00_vorher_cryo.png` | Vorher (alte Optik, Türkis-HUD, harte Sichtmaske) |
| `01_medbay_cryo.png` | Medbay, Lampe an: Zone A (Strahl), B (Raumlicht), C (abgedunkelt) |
| `02_corridor_a.png` | Korridor mit rotem Notlicht, Schotten mit Gelb-Schwarz, Sektionscode am Boden |
| `03_engineering.png` | Engineering, Riffelblech, Maschinenblöcke, Bernstein-Status-Lampen |
| `04_pod_deck_no_power.png` | Kapseldeck ohne Strom: nur rotes Notlicht |
| `05_storage_b.png` | Lager B mit Sektionscode |
| `06_listener.png` | Lauscher im Strahl (Debug-Ansicht an, damit er sicher im Bild ist) |
| `07_jumpscare.png` | Jumpscare: Licht von unten, Mandibeln, Chitin-Glanz |
| `08_crew.png` | Crew-Quartier |
| `09_cryo_lamp_off.png` | Kryo-Bucht ohne Taschenlampe |
| `uebersicht.png` / `uebersicht_graustufen.png` | Alle Bilder, farbig und in Graustufen (Graustufen-Test) |

Ablauf (ohne Erklärung vorab):

1. Jeder Person die Bilder 01–09 einzeln zeigen (vorher keine Hinweise geben).
2. Fragen: „Wo ist die Spielfigur?“, „Siehst du ein Monster?“, „Was kannst du benutzen?“
3. Dasselbe mit `uebersicht_graustufen.png` wiederholen (Graustufen-Test).
4. Bestanden, wenn alle drei Personen Spieler, Lauscher und benutzbare Objekte (Spinde,
   Items, Pulte mit Bernstein-Lampe) ohne Hilfe finden.

| Person | Spieler erkannt | Lauscher erkannt | Benutzbares erkannt | Graustufen ok | Bemerkung |
| --- | --- | --- | --- | --- | --- |
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |

## 3. Automatisch geprüft (`--test=art`)

Palette wirkt überall (AP-01), Art-Check-Bericht `docs/ART_CHECK.md` (AP-02), Notlicht nur
ohne Strom und kein gebackenes Licht (AP-03), Taschenlampe 32° kaltweiß, Zone C 12 % mit 7°
weichem Rand (AP-04), Schattenkopien aller geschnittenen Flächen (AP-05), Effekte einzeln
bis 0, kein Flackern über 1 Hz mit „Blitze aus", höchstens 3 Ausfälle pro Sekunde (AP-06),
Stufenwechsel zur Laufzeit und Niedrig als Standard auf dem Deck (AP-07), Lauscher-Material
und Jumpscare-Merkmal (AP-09), Farb-Test (keine verbotenen Farben in Licht und Leuchtflächen).
