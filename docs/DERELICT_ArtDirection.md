# DERELICT – Art Direction & Technical-Art-Vorgaben

> **An die Coding-KI:** Diese Datei ergänzt `DERELICT_Spezifikation.md` und `DERELICT_Phase2.md` und ist ab Phase 2 verbindlich. Wo sie einer älteren Aussage widerspricht (z. B. „realistischer Stil“, ORM-Budget aus P2-01, Licht-Setup aus P2-02), gilt diese Datei. **Phase 1 (P1-01 bis P1-10) bleibt reine Graubox und wird nicht verändert.** Alle bestehenden Klassen, Signale, Autoloads und Architektur-Regeln bleiben unverändert; neue Dinge kommen nur hinzu. Zahlen sind Startwerte und werden als `@export` bzw. in Resources einstellbar gemacht.

---

## 1. Stil in einem Satz

**Atmosphärischer Semi-Realismus im Cassette-Futurism-Look:** ein billig und robust gebautes analoges Industrieschiff – Röhrenmonitore, Kippschalter, nackte Rohre, schwere Schotten – aus sauberer Mid-Poly-Geometrie mit wenigen, ehrlichen Materialien, das fast nur durch hartes, kontrastreiches Licht lebt.

**Referenzen:** *Alien* (1979, Nostromo), *Signalis*, *Routine*. Nicht: glänzendes Hochglanz-Sci-Fi, Hologramme, Touchscreens, Neon, Fotoscan-Realismus.

**Leitsatz für Biotechnica:** *Gebaut für Fracht, nicht für Menschen.* Alles ist funktional, standardisiert, gewartet nach Budget – und seit dem Ausbruch verlassen.

### Drei Prüffragen für jedes Asset und jede Szene

1. **Graustufen-Test:** Ist das Bild auch in Schwarzweiß lesbar? Spieler, Alien, benutzbare Objekte und Wege müssen sich über Helligkeit und Form unterscheiden, nicht nur über Farbe.
2. **Silhouetten-Test:** Ist das Objekt aus 55° Schrägsicht bei FOV 35° an der Umriss-Form erkennbar?
3. **Farb-Test:** Benutzt es eine Signalfarbe (Abschnitt 3.2)? Wenn ja: Ist es wirklich ein Signal?

---

## 2. Formensprache & Umwelt

### 2.1 Grundregeln

- **Kanten statt Kurven:** harte Formen mit 45°-Fasen (Bevel 2–4 cm) an allen sichtbaren Außenkanten. Fasen fangen Streiflicht der Taschenlampe und machen Formen im Dunkeln lesbar. Runde Formen nur bei Rohren, Druckbehältern, Kryo-Kapseln und Bullaugen.
- **Schwere Rahmen:** Wände bestehen aus Paneelen in dicken Rahmen. Türen sind Schotten mit 20–30 cm starkem Rahmen, Schiebeblatt und sichtbarer Mechanik (Hydraulikzylinder, Handkurbel für den stromlosen Modus).
- **Technik liegt offen:** Rohrbündel, Kabelkanäle und Lüftungsgitter sind an Wänden sichtbar verlegt und mit Schellen befestigt. Rohre tragen kleine Farbbanderolen (entsättigt, siehe 3.1), keine leuchtenden Farben.
- **Analoge Bedienung:** CRT-Monitore mit dicken Gehäusen und gewölbtem Glas, Kippschalter mit Schutzkappen, Drehregler, Segmentanzeigen, Zeigerinstrumente, Kartenleser mit Schlitz, Nadeldrucker, Kassettenlaufwerke. **Keine** Touchscreens, Hologramme, Flachbildschirme, schwebenden UI-Elemente in der Welt.
- **Gebrauch und Verfall:** Abrieb an Kanten (Lack weg, Stahl sichtbar), Ölflecken am Boden, vergilbte Kunststoffe, provisorische Reparaturen (Klebeband, Kabelbinder, handgeschriebene Zettel). Seit dem Ausbruch: Kratzspuren, Schleim, Blut, umgestürzte Wagen.
- **Mid-Poly statt High-Detail:** Form kommt aus Geometrie und Fasen, nicht aus Normal-Map-Mikrodetails. Kleine Details (Schrauben, Nieten, Schrift) liegen im Trim-Sheet oder als Decal.

### 2.2 Lesbarkeit aus der Schrägsicht

Aus 55° Neigung sieht der Spieler vor allem **Böden und Wandoberkanten**. Deshalb:

- **Der Boden ist die wichtigste Fläche:** Laufwege als Bodenstreifen, Sektionscodes groß auf den Boden schabloniert (z. B. `MED-02`, `ENG-01`), Gefahrenzonen als Gelb-Schwarz-Streifen, Gitterroste über Kabelschächten. Orientierung entsteht von oben.
- **Cutaway-Deckel:** Abgeschnittene Wände enden in einer sauberen, dunklen Schnittkante (Farbe `#0E0F10`, keine Textur), damit der Schnitt gewollt aussieht (Details in 5.3).
- **Keine sichtbaren Decken:** Decken werden nicht gerendert. Lampen hängen an der Wand-Oberkante oder an Auslegern.
- **Interaktives zeigt sich über Licht:** Benutzbare Objekte tragen eine kleine bernsteinfarbene Status-Lampe oder einen leuchtenden Bildschirm. Keine Umriss-Shader im Normalfall (nur als Barrierefreiheits-Option, siehe 5.5).
- **Mindestgröße für Form-Details:** Was kleiner als ca. 30 cm ist, braucht keine eigene Geometrie-Detaillierung – es ist von oben nur ein Fleck.

### 2.3 `RoomModule`-Baukasten

Alle Räume werden aus einem gemeinsamen Baukasten gebaut, der zum bestehenden `RoomModule`-System (Andockpunkte `door_*`) passt.

- **Raster:** 2 m in X/Z, Wandhöhe 3 m, Türöffnung 2 m breit (Schott inklusive Rahmen = 1 Rastereinheit). Alle Kit-Teile rasten auf diesem Raster ein; Pivot an der Rasterecke am Boden.
- **Kit-Grundsatz (ca. 25 Teile):** Wand gerade (glatt / mit Paneel / mit Rohrbündel / mit Lüftungsgitter / mit Fenster), Innenecke, Außenecke, Wandende, Schott (Rahmen + Blatt getrennt), Bodenplatte (glatt / Riffelblech / Gitterrost), Bodenrand mit Fußleiste, Rohrsegmente (gerade, Bogen 90°, T-Stück, Ventil), Kabelkanal, Wandlampe (Käfig), Notlicht, Terminal-Nische.
- **Sektions-Varianten** entstehen durch Austausch weniger Teile und Materialien, nicht durch neue Kits:
  - **Medbay:** cremeweiße, abwaschbare Kunststoffpaneele (vergilbt), Fliesenboden, Edelstahl-Einrichtung, Vorhangschienen, Kryo-Röhren.
  - **Engineering Bay:** rohes Metall, Riffelblech und Gitterroste, dichte Rohrbündel, große Maschinenblöcke, ölverschmierte Böden.
  - **Rettungskapsel-Deck:** blaugraue Paneele, schwere Startschienen, viel Gelb-Schwarz, Kapseln mit Bullauge.
- **Hero-Assets** (eigene Texturen, höchstens 6 im Slice): Kryo-Kapsel, CRT-Terminal (Varianten durch Bildschirminhalt), Verteilerpult, Sicherungskasten, Rettungskapsel, Spind (Versteck).

### 2.4 Biotechnica als Marke

- Eigenes, erfundenes Logo: einfache geometrische Form (z. B. stilisierte Zelle in einem Sechseck), einfarbig, als Schablone oder Aufkleber.
- Typografie in der Welt: Schablonenschrift und eine schmale, technische Grotesk; Großbuchstaben, Kürzel und Nummern (`DECK C · SEKTION 04`, `NICHT BETRETEN`, `DRUCKAUSGLEICH`).
- Sprache der Beschriftungen in der Welt: Englisch als Schiffsstandard, damit Texturen nicht übersetzt werden müssen. Spielrelevante Texte (Dokumente, UI) bleiben über `tr()` übersetzbar.
- Keine echten Marken, Logos oder Designs aus Filmen nachbilden.

---

## 3. Farb- und Materialpalette

### 3.1 Grundmaterialien des Schiffs

Das Schiff ist entsättigt. Farbe entsteht durch Licht, nicht durch Albedo.

| Material | Albedo (sRGB) | Rauheit | Metallic | Einsatz |
| --- | --- | --- | --- | --- |
| Anthrazit-Lack | `#2B2D30` | 0,55–0,65 | 0 | Rahmen, Maschinen, Schottblätter |
| Blaugrau-Paneel | `#4A5560` | 0,50–0,60 | 0 | Wandpaneele, Kapseldeck |
| Gebürsteter Stahl | `#8C9196` | 0,30–0,40 (anisotrop) | 1 | Geländer, Edelstahl-Möbel, abgeriebene Kanten |
| Abgenutzter Lack (Kanten) | Lackfarbe → Stahl | 0,45 → 0,35 | 0 → 1 | Kantenabrieb im Trim-Sheet |
| Riffelblech / Gitterrost | `#5E6266` | 0,40–0,55 | 1 | Böden Engineering |
| Gummi / Bodenbelag | `#1E1F21` | 0,85–0,95 | 0 | Fußleisten, Matten, Kabelmantel |
| Medbay-Kunststoff | `#B5B1A6` | 0,40–0,50 | 0 | Medbay-Paneele, Gerätegehäuse |
| Rohr-Banderolen | entsättigt: Graublau `#5B6B7A`, Ocker `#8A7A55`, Graugrün `#5F6B5C` | 0,6 | 0 | Rohrkennzeichnung |

Regeln:
- Kein Albedo heller als ca. `#C8C8C8` und kein dunkleres als ca. `#1A1A1A`, außer Markierungen und Decals. Kontrast entsteht im Licht.
- Variation über **Rauheit** (Abrieb, Fingerabdrücke, Wasserflecken, Öl), nicht über feine Normal-Details.
- Pro Raum höchstens 3 Grundmaterialien plus Trim-Sheets und Decals.

### 3.2 Licht- und Signalfarben (strikte Hierarchie)

Jede Signalfarbe hat genau eine Bedeutung. Keine andere gesättigte Farbe kommt im Schiff vor.

| Rang | Farbe | Lichtfarbe (Richtwert) | Bedeutung | Regeln |
| --- | --- | --- | --- | --- |
| 1 | **Kaltweiß** | `#DCE6FF` (ca. 6500–7000 K) | Die Taschenlampe = der Spieler | Einzige weiße Lichtquelle mit hartem Schatten. Nichts in der Welt ist heller oder weißer. |
| 2 | **Rot** | `#FF2A1A` | Notlicht, Alarm, Gefahr für das Leben | Gedämpft und flächig. Alarm pulsiert langsam (höchstens 1 Puls pro Sekunde). Rot ist nie „benutzbar“. |
| 3 | **Bernstein** | `#FFB000` | Information und Bedienung: Terminals, CRT-Schrift, Status-Lampen, benutzbare Objekte | Ruhig und konstant, nie blinkend außer bei Fortschritt (Fluchtweg-Schritt). |
| 4 | **Gelb-Schwarz** | Decal, kein Licht: `#D9A800` / `#111111` | Physische Gefahr und Kanten: Schottkanten, Startschienen, Absturzkanten, Druckbereiche | Immer als Streifenmuster, nie als Fläche. |
| – | Neutral warm | `#FFD9A8` (ca. 3200 K), sehr gedämpft | Reste normaler Beleuchtung, wenn eine Sektion Strom hat | Nur als schwache Grundbeleuchtung, nie heller als die Taschenlampe. |

Verboten im Schiff: Grün, Cyan, Magenta, Neonblau, Regenbogen-Effekte. **Aliens tragen keine Signalfarbe** – sie werden über Helligkeit, Glanz und Form erkannt (Abschnitt 4).

**Farbenblindheit:** Rot und Bernstein sind für viele Menschen schwer unterscheidbar. Deshalb unterscheiden sie sich zusätzlich durch Verhalten und Form: Rot ist flächig und pulsiert, Bernstein ist punktförmig, konstant und sitzt immer auf einem Gerät. Gelb-Schwarz ist immer gestreift.

### 3.3 Texturen und Trim-Sheets

- **Trim-Sheets (2048×2048):** höchstens 3 für den Slice – (1) Wand- und Paneel-Trims, (2) Metall-, Rohr- und Maschinen-Trims, (3) Medbay-Kunststoff-Trims. Kanäle: Albedo, Normal, ORM.
- **Kachelbare Materialien (1024×1024):** höchstens 6 – Bodenplatte, Riffelblech, Gitterrost, Fliesen, Gummi, Lack-Basis.
- **Decal-Atlas (2048×2048):** Schablonenschrift, Sektionscodes, Gelb-Schwarz-Streifen, Logos, Ölflecken, Kratzspuren, Blut, Schleimspuren.
- **Hero-Assets:** 1024, nur Kryo-Kapsel und Rettungskapsel bis 2048.
- **Texeldichte:** 256 px/m für Umgebung (aus der Draufsicht völlig ausreichend), 512 px/m für Hero-Assets, die im Jumpscare im Hintergrund sichtbar sein können.
- **Fokus der Texturen:** Rauheit und Metall-Masken tragen das Material; Normal-Maps nur für Paneelfugen, Nieten und Fasen. Keine 4K-Texturen, keine Fotoscan-Mikrodetails.

### 3.4 Bezug zu den Asset-Quellen

- **Poly Haven / ambientCG** (CC0): weiterhin gut für kachelbare Basismaterialien. Vor dem Einsatz entsättigen, auf 1K reduzieren und an die Palette (3.1) angleichen.
- **Fotogrammetrie-Scans (z. B. Megascans):** nicht für Schiffs-Hardsurface verwenden (passt nicht zum Trim-Sheet-Look). Höchstens für organische Dinge wie Schleim-Untergrund oder Dreck-Decals.
- **Kitbash-Packs:** nur Sci-Fi-Industrie-Packs mit Mid-Poly und eigenem Trim-Sheet oder einfachen Materialien; Materialien werden auf unsere Palette umgestellt.
- **KI-generierte Modelle:** nur für kleine Props unter ca. 1 m oder als Grundlage, die in Blender auf saubere Mid-Poly-Topologie gebracht wird.

---

## 4. Alien-Design-Richtlinien (Release-Aliens)

Gemeinsame Regeln:
- Jedes Alien ist an seiner **Silhouette von oben** erkennbar, bevor man Details sieht, und an **einem Gesichtsmerkmal** im Jumpscare.
- Unterschiede entstehen über **Form, Helligkeit und Glanz**, nie über Signalfarben. Feuchte Oberflächen erzeugen harte Glanzpunkte im Taschenlampenstrahl; das ist das wichtigste Erkennungsmittel im Dunkeln.
- Budget pro Alien: 15.000–25.000 Dreiecke, ein Material, eine 2K-Texturset (Albedo, Normal, ORM), optional eine Emissions-Maske nur für Augen-Reflexe.
- Animationswege bleiben wie in der Spezifikation festgelegt (Lauscher und Brüter prozedural, Schatten per Bibliothek).

### 4.1 Lauscher (`listener`)

| Merkmal | Vorgabe |
| --- | --- |
| Silhouette von oben | Flacher, breiter **Stern**: ovaler Körper mit 6 langen, geknickten Beinen radial nach außen. Höhe ca. 1,0 m, Spannweite ca. 2,2 m. Liest sich wie ein großer Spinnenschatten auf dem Boden. |
| Kopf | Augenlos, glatt, länglich. Seitlich zwei dünne, fächerartige Hörmembranen, die sich bei Geräuschen aufstellen. |
| Oberfläche | Nasses, fast schwarzes Chitin (Albedo `#16130F`), Rauheit 0,15–0,25 mit Clearcoat. Ergibt scharfe Glanzlinien an jeder Panzerkante im Lampenlicht. Membranen dünn und durchscheinend (Rückseite hell, wenn Licht dahinter fällt). |
| Erkennungszeichen in der Übersicht | Glanzlinien der Beine flackern rhythmisch beim Laufen; Membranen klappen sichtbar auf, wenn es lauscht (Kopfbewegung aus `LookAtModifier3D`). |
| Jumpscare-Merkmal | Kopf teilt sich in vier Mandibeln, die radial aufklappen; Membranen spreizen sich wie ein Kragen. Beleuchtung von unten, Glanz auf den Mandibeln. |

### 4.2 Schatten (`shade`)

| Merkmal | Vorgabe |
| --- | --- |
| Silhouette von oben | **Schmal und lang:** sehr dünner, menschenähnlicher Körper, 2,4–2,6 m groß, überlange Arme. Von oben vor allem Schultern und Kopf, dazu ein extrem langer Schlagschatten der Taschenlampe an Wand und Boden – der Schatten ist größer als das Wesen. |
| Kopf | Schmales Gesicht ohne Nase, große, tief liegende Augen, lange dünne Zähne. |
| Oberfläche | **Frisst Licht:** fast schwarz, matt (Albedo `#0B0B0C`, Rauheit 0,9–1,0), kein Clearcoat. Nur Augen und Zähne sind nass und glänzend; die Augen haben einen Augenreflex wie bei Katzen (kleine Emissionsmaske, die nur im direkten Lampenlicht aufleuchtet). |
| Erkennungszeichen in der Übersicht | Im Dunkeln nur zwei Lichtpunkte (Augenreflex). Lampen in seiner Nähe flackern (bestehende Spielregel). Bewegt sich langsamer als normal abgespielte Animationen (ca. 0,8× Geschwindigkeit) mit plötzlichen schnellen Schritten. |
| Jumpscare-Merkmal | Das Gesicht ist zunächst nicht zu sehen, nur die Augen; dann erscheint das Gesicht schlagartig im Lampenlicht mit geöffnetem Mund. Mit „Lichtblitze aus“ ohne Flackern, nur harter Schnitt. |

### 4.3 Brüter (`brood`)

| Merkmal | Vorgabe |
| --- | --- |
| Silhouette von oben | **Rund und massig:** tropfenförmiger, schneckenartiger Körper (ca. 1,4 m hoch, 2,5 m lang) mit einem Kranz aus 6–8 Tentakeln vorne. Hinterlässt eine glänzende Schleimspur. Drohnen: kleine sechsbeinige Spinnen (ca. 30 cm), gleiche Materialfamilie. |
| Kopf | Kein klarer Kopf; vorne eine runde, von Tentakeln umgebene Öffnung mit Zahnringen. |
| Oberfläche | Fleischig-grau mit dunkleren, ölig braun-grünlichen Adern (die einzige erlaubte organische Farbe im Spiel, stark entsättigt). Sehr glänzender Schleim (Rauheit 0,05–0,10), leichter Durchscheineffekt an dünnen Stellen. |
| Erkennungszeichen in der Übersicht | Schleimspuren und Nester als glänzende Decals, die im Lampenlicht hell aufleuchten. Nester an Wänden pulsieren langsam (Vertex-Animation per Shader, keine Keyframes). |
| Jumpscare-Merkmal | Tentakel schließen sich von den Bildrändern um die Kamera, die Öffnung kommt frontal näher; kurz rinnt Schleim über das Bild (Bildschirm-Overlay). |

### 4.4 Spätere Aliens (Kurzregel)

- **Mimik (`mimic`):** menschenähnlich, glatte, leicht wachsartige Haut (Rauheit 0,35), getarnt als Objekt mit Biotechnica-Materialien; verrät sich nur durch falsche Glanzpunkte.
- **Koloss (`brute`):** massiver Vierbeiner, raue Panzerplatten (Rauheit 0,7), breiteste Silhouette im Spiel.

---

## 5. Shader, Beleuchtung & Post-Processing (Godot 4, Forward+)

Diese Abschnitte beschreiben das Ziel-Verhalten. Die technische Umsetzung entscheidet die KI im jeweiligen Art-Pass-Schritt (Abschnitt 8).

### 5.1 Licht-Grundsatz

- **Dunkelheit ist der Normalzustand.** Grundhelligkeit (Ambient) so niedrig, dass unbeleuchtete Flächen fast schwarz sind, aber Wand-Oberkanten und Silhouetten im roten Notlicht noch lesbar bleiben.
- **Feste Belichtung:** keine automatische Belichtungsanpassung, sie würde Dunkelheit aufhellen.
- **Licht muss zum Stromsystem passen:** Sektionen können durch `PowerGrid` an- und ausgehen. Licht, das sich schaltet, darf daher **nicht in Lightmaps gebacken** sein. Gebacken (`LightmapGI`) wird höchstens ein sehr schwaches, immer vorhandenes indirektes Grundlicht. Alle schaltbaren Lampen sind dynamisch.
- **Wenige Schatten, viele Lichter:** Die meisten Wandlampen und Notlichter sind dynamisch, aber **ohne Schatten** (günstig im Forward+-Clustering). Schatten werfen nur die Taschenlampe und wenige gezielt gesetzte Schlüssellichter (Budget in Abschnitt 6).
- **Tonemapping:** AgX, damit helle Lichtkegel nicht ins reine Weiß kippen und Signalfarben gesättigt bleiben.

### 5.2 Taschenlampe und 100°-Sichtkegel

Die Taschenlampe (`SpotLight3D`, Schatten an) ist mit ca. 30–35° deutlich enger als der Sichtkegel (100°). Daraus ergeben sich drei Zonen:

| Zone | Wo | Darstellung |
| --- | --- | --- |
| A – Im Lichtstrahl | Innerhalb des Taschenlampen-Kegels | Volle Beleuchtung, harte Schatten, Glanzpunkte. Hier entsteht der Schrecken: Aliens werden erst im Strahl wirklich sichtbar. |
| B – Im Sichtkegel, unbeleuchtet | Innerhalb 100°, außerhalb des Strahls | Normale Szene mit Raumlicht/Notlicht; fast dunkel, Silhouetten lesbar. Objekte in `hidden_outside_vision` sind sichtbar. |
| C – Außerhalb des Sichtkegels | Rest des Bildes | Overlay dunkelt auf ca. 10–15 % Helligkeit ab und entsättigt stark. Wände und Böden bleiben schemenhaft für die Orientierung. Objekte in `hidden_outside_vision` werden ausgeblendet (bestehende Regel). |

- Übergang zwischen B und C weich über ca. 6–8°.
- **Sichtbarer Lichtstrahl:** Auf Mittel/Hoch sorgt dünner volumetrischer Nebel dafür, dass der Strahl im Raum sichtbar ist. Auf Niedrig (Steam Deck) ersetzt ein einfacher, additiver Lichtkegel-Mesh mit weichem Rand den Nebel.
- Schatten der Taschenlampe haben Vorrang vor allen anderen Schatten (höchste Auflösung im Schatten-Atlas).

### 5.3 Wand-Cutaway

- Wände zwischen Kamera und Spieler werden auf ca. 1,0–1,2 m Höhe **abgeschnitten, nicht transparent gemacht** (Transparenz ist teuer und wirkt matschig).
- Schnittkante als dunkler, flacher Deckel (`#0E0F10`), damit der Schnitt gewollt aussieht.
- **Kein Licht-Leck:** Abgeschnittene Wände müssen weiterhin vollen Schatten werfen, damit die Taschenlampe nicht in Nachbarräume leuchtet. Vorgabe: Schattenwurf von einer ungeschnittenen Version der Wand (z. B. separate, nur Schatten werfende Geometrie). Die genaue Lösung wählt die KI.
- Übergang beim Schneiden kurz animiert (ca. 0,15 s), damit es nicht flackert, wenn man an einer Wand entlangläuft.

### 5.4 Post-Processing-Stapel

Reihenfolge und Zielwerte, bezogen auf 1280×800:

| Effekt | Vorgabe | Stufe Niedrig (Deck) |
| --- | --- | --- |
| Tonemapping | AgX, feste Belichtung | gleich |
| Glow | Nur für Emissives (CRT, Status-Lampen, Notlicht); hohe Schwelle, damit die Taschenlampe nicht verschwimmt | reduziert |
| SSAO | Leicht, für Bodenkontakt von Props | aus (AO liegt in den Trim-Sheets) |
| Volumetrischer Nebel | Dünn, für sichtbaren Lichtstrahl und Dampf | aus (Ersatz: Lichtkegel-Mesh, Dampf-Partikel) |
| Film-Grain | Subtil, ca. 2–4 % Intensität, animiert, nach dem Tonemapping | an (billig) |
| Vignette | Leicht, verstärkt das Tunnelgefühl | an |
| Chromatische Aberration | **Pulsabhängig:** Grundwert 0; steigt mit dem Herzschlag-Wert des Spielers (gleicher Wert wie Herzschlag-Audio aus P2-12) auf höchstens ca. 2–3 px am Bildrand, Bildmitte immer scharf. Höchstwert nur im Jumpscare. | an, gleiche Werte |
| CRT-Effekt (Scanlines, Wölbung) | **Nur auf Bildschirmen in der Welt**, nie als Vollbild-Filter | gleich |

### 5.5 Barrierefreiheit

| Option | Wirkung |
| --- | --- |
| Lichtblitze aus (bestehend) | Kein Blitzen im Jumpscare, kein Lampenflackern schneller als 1 Hz, Alarm-Pulsieren nur als sanftes Ein- und Ausblenden. Grundsätzlich nie mehr als 3 Blitze pro Sekunde, auch nicht mit Option an. |
| Bildeffekte (neu, Schieberegler) | Film-Grain, chromatische Aberration und Vignette getrennt regelbar bis 0. |
| Kamera-Wackeln (neu) | Stufen Voll / Reduziert / Aus, auch für den Jumpscare. |
| Interaktions-Hervorhebung (neu) | Optional dezente bernsteinfarbene Kontur um benutzbare Objekte in Reichweite. |
| Helligkeit (bestehend, P2-14) | Kalibrierbild muss die Zonen A, B und C zeigen. |
| Jumpscare-Intensität (bestehend) | Unverändert. |

---

## 6. Technical-Art-Budgets (Ziel: Steam Deck, 1280×800, Godot 4.7+, Forward+)

Alle Werte sind Startwerte und werden in P2-15 bzw. im Art-Pass mit dem Godot-Profiler geprüft.

### 6.1 Geometrie

| Element | Dreiecke |
| --- | --- |
| Kit-Teil (Wand, Boden, Rohr) | 200–1.500 |
| Kleines Prop (< 1 m) | 300–1.500 |
| Mittleres Prop (Möbel, Gerät) | 1.500–6.000 |
| Hero-Asset | 8.000–20.000 |
| Alien | 15.000–25.000 |
| Drohne (Brüter) | 2.000–4.000 |
| **Gleichzeitig sichtbar (Niedrig)** | **höchstens ca. 250.000** |

- Automatische Mesh-LODs beim Import aktiv lassen.
- Wiederholte Kleinteile (Schellen, Schrauben-Platten, Kabelhalter) als `MultiMesh`.
- Räume, die nicht an den aktuellen Raum angrenzen, werden über das `RoomModule` ausgeblendet; Occlusion Culling bringt bei der Draufsicht mit Cutaway wenig.
- Richtwert: höchstens ca. 1.000 sichtbare Draw Calls auf Niedrig.

### 6.2 Texturen

| Typ | Größe |
| --- | --- |
| Trim-Sheets (max. 3) | 2048 |
| Kachelbare Materialien (max. 6) | 1024 |
| Decal-Atlas | 2048 |
| Hero-Assets | 1024 (Kapseln bis 2048) |
| Kleine Props | 512–1024 |
| Aliens | 2048 |

- VRAM-Kompression für alle 3D-Texturen; Mipmaps an.
- Ziel für den Slice: unter ca. 1,5 GB Texturspeicher.
- Höchstens ca. 20 verschiedene Materialien pro Raum.

### 6.3 Licht und Schatten

| Wert | Niedrig (Deck) | Mittel | Hoch |
| --- | --- | --- | --- |
| Schattenwerfende Lichter gleichzeitig sichtbar | 3 (Taschenlampe + 2) | 4 | 6 |
| Dynamische Lichter ohne Schatten pro Raum | bis 12 | bis 16 | bis 24 |
| Schatten-Atlas (positional) | 2048 | 4096 | 4096 |
| Schattenfilter | weich, niedrigste Qualität | mittel | hoch |
| Volumetrischer Nebel | aus | an, niedrige Auflösung | an |

### 6.4 Qualitätsstufen und Auflösung

| Stufe | 3D-Auflösung | Upscaling | Kantenglättung | Ziel |
| --- | --- | --- | --- | --- |
| Niedrig (Steam-Deck-Standard) | 75 % | FSR 1 | FXAA | 40 FPS stabil (40-Hz-Modus) |
| Mittel | 85 % | FSR 1 | FXAA | 60 FPS auf Mittelklasse-PC |
| Hoch | 100 % | – oder FSR 2 als Option | TAA bzw. FSR 2 | 60 FPS auf aktueller Hardware |

- Auf dem Deck zuerst FSR 1 messen; FSR 2 nur, wenn die Messung zeigt, dass es dort bezahlbar ist.
- Die Qualitätsstufen bleiben die bestehende Resource aus P2-02; sie bekommt die neuen Werte.

---

## 7. Auswirkungen auf die bereits umgesetzte Phase 2

Phase 2 wurde nach der alten Spezifikation gebaut. Folgende Teile sind betroffen:

| Bereich | Alter Stand | Neuer Stand | Aufwand |
| --- | --- | --- | --- |
| P2-01 Import-Regeln | ORM, 2K überall, 150.000 Dreiecke pro Raum, Poly-Haven-Testasset | Trim-Sheets, Budgets aus Abschnitt 6, Material-Palette | gering (Regeln und `LICENSES.md` bleiben) |
| P2-02 Licht & Rendering | `LightmapGI` für statisches Licht, SSAO, Nebel, Tonemapping AgX/Filmic | Schaltbare Lampen dynamisch ohne Schatten, kein gebackenes Direktlicht, AgX fest, neuer Post-Stapel | **mittel – wichtig:** Gebackenes Licht schaltet sich mit dem `PowerGrid` nicht ab |
| P2-04 bis P2-06 Räume | „finale Optik“ im realistischen Stil | Umbau auf `RoomModule`-Baukasten und Palette | **hoch** (Asset-Arbeit, Logik bleibt) |
| P2-07 Stromsystem | Licht aus/an | Zusätzlich Wechsel zwischen neutral-warmer Grundbeleuchtung und rotem Notlicht | gering |
| P2-12 Audio | Herzschlag-Wert | Wert wird zusätzlich an die chromatische Aberration gegeben | gering |
| P2-14 Einstellungen | Grafikstufe, Helligkeit, „Lichtblitze aus“ | Zusätzlich Bildeffekte, Kamera-Wackeln, Interaktions-Hervorhebung | gering |
| P2-15 Steam Deck | 40 FPS, FSR an | Neue Budgets und Stufen aus Abschnitt 6 | Messung wiederholen |
| P2-17 Lauscher | Modell nach altem Stil | Silhouette und Material nach 4.1 | mittel (Modell tauschen, Animation bleibt) |
| P2-18 Jumpscare | Licht „von unten oder Taschenlampe“ | Unverändert, plus Jumpscare-Merkmal aus 4.1 und neue Barrierefreiheits-Regeln | gering |

Unverändert bleiben: alle Systeme und deren Code-Bezeichner (`RoomModule`, `PowerGrid`, `EscapeManager`, `Director`, `StimulusBus`, `Net`, `AlienData`, Signale usw.), Gameplay-Werte und die Phase-1-Aufgaben.

---

## 8. Art-Pass für den Vertical Slice (Aufgaben AP-01 bis AP-10)

Der Art-Pass stellt den bestehenden Slice auf die neue Art Direction um. Er wird nach Phase 2 und vor dem Playtest-Gate (P2-16) bzw. vor Phase 3 erledigt. Reihenfolge wie aufgelistet; jede Aufgabe hat eine Prüfung.

| ID | Aufgabe | Hängt ab von |
| --- | --- | --- |
| AP-01 | Palette und Licht-Farben als Resources | – |
| AP-02 | Import-Regeln und Budgets aktualisieren | AP-01 |
| AP-03 | Licht-Umbau: schaltbares Licht dynamisch | AP-01 |
| AP-04 | Taschenlampe und Drei-Zonen-Sichtkegel | AP-03 |
| AP-05 | Cutaway mit Schnittdeckel und ohne Licht-Leck | AP-03 |
| AP-06 | Post-Processing-Stapel und Barrierefreiheit | AP-04 |
| AP-07 | Qualitätsstufen neu einstellen | AP-06 |
| AP-08 | Räume auf `RoomModule`-Baukasten umstellen | AP-02 |
| AP-09 | Lauscher-Material und Jumpscare-Merkmal | AP-02 |
| AP-10 | Steam-Deck-Messung und Art-Gate | alle |

### AP-01 Palette und Licht-Farben als Resources
- Grundmaterialien aus 3.1 als gemeinsame Material-Resources; Licht- und Signalfarben aus 3.2 als eine zentrale Resource, die alle Lampen, Terminals und Shader lesen.
- **Prüfung:** Ändern einer Signalfarbe an einer Stelle ändert sie im ganzen Slice.

### AP-02 Import-Regeln und Budgets aktualisieren
- P2-01-Regeln um Trim-Sheets, Decal-Atlas, Texturgrößen und Dreiecks-Budgets aus Abschnitt 6 ergänzen; neuer Ordner `res://art/trims/`.
- Kleines Prüfskript oder Editor-Werkzeug, das zu große Texturen und Meshes über Budget meldet.
- **Prüfung:** Das Werkzeug listet alle Verstöße im Slice auf.

### AP-03 Licht-Umbau
- Schaltbare Lampen auf dynamisch ohne Schatten umstellen; gebackenes Direktlicht entfernen; höchstens schwaches, immer vorhandenes indirektes Grundlicht bleibt gebacken.
- `PowerGrid`-Zustand schaltet zwischen neutral-warmer Grundbeleuchtung (Strom an) und rotem Notlicht (Strom aus).
- Feste Belichtung, AgX.
- **Prüfung:** Strom aus im Kapseldeck → nur noch rotes Notlicht, keine Reste gebackenen Lichts sichtbar.

### AP-04 Taschenlampe und Drei-Zonen-Sichtkegel
- Lichtfarbe kaltweiß, Kegel ca. 30–35°, Schatten mit Vorrang.
- Sichtkegel-Overlay mit Zonen A/B/C und weichem Übergang (5.2); sichtbarer Strahl per Nebel (Mittel/Hoch) oder Lichtkegel-Mesh (Niedrig).
- **Prüfung:** Screenshot-Reihe zeigt alle drei Zonen deutlich; Graustufen-Test (Abschnitt 1) bestanden.

### AP-05 Cutaway mit Schnittdeckel
- Schneiden statt Transparenz, dunkler Deckel, weicher Übergang, Schattenwurf durch ungeschnittene Wand.
- **Prüfung:** Taschenlampe leuchtet nie durch eine abgeschnittene Wand in den Nachbarraum.

### AP-06 Post-Processing und Barrierefreiheit
- Stapel aus 5.4; chromatische Aberration an den Herzschlag-Wert gekoppelt.
- Neue Optionen aus 5.5 in den Einstellungen (P2-14), gespeichert.
- **Prüfung:** Alle Effekte lassen sich einzeln auf 0 regeln; mit „Lichtblitze aus“ gibt es im ganzen Slice kein Flackern über 1 Hz.

### AP-07 Qualitätsstufen
- Bestehende Qualitäts-Resource aus P2-02 mit den Werten aus 6.3 und 6.4 befüllen.
- **Prüfung:** Umschalten zur Laufzeit funktioniert, Niedrig ist Standard auf dem Steam Deck.

### AP-08 Räume umstellen
- Medbay, Engineering, Korridore und Kapseldeck aus dem Baukasten (2.3) neu zusammensetzen; Spawnpunkte, Verstecke, Andockpunkte und Kollision bleiben an derselben Stelle wie bisher.
- Bodenmarkierungen und Sektionscodes nach 2.2.
- **Prüfung:** Gameplay unverändert (gleiche Wege, Verstecke, Item-Punkte); jeder Raum besteht den Silhouetten- und Graustufen-Test.

### AP-09 Lauscher-Material und Jumpscare-Merkmal
- Modell und Material nach 4.1; prozedurale Animation aus P2-17 bleibt.
- Jumpscare zeigt Mandibeln und Membran-Kragen.
- **Prüfung:** Lauscher ist im Strahl an Glanzlinien erkennbar und außerhalb des Strahls nur als Silhouette.

### AP-10 Steam-Deck-Messung und Art-Gate
- P2-15-Messung mit neuen Budgets wiederholen; Messwerte pro Raum dokumentieren.
- **Prüfung = Art-Gate:** Auf Niedrig mindestens 40 FPS in jedem Raum; drei Testpersonen erkennen auf Screenshots ohne Erklärung Spieler, Lauscher und benutzbare Objekte.

---

## 9. Änderungsprotokoll der Spezifikation

Folgende Stellen in `DERELICT_Spezifikation.md` wurden an den neuen Stil angepasst. Code-Bezeichner, Klassen, Signale und Phase-1-Aufgaben sind unverändert.

| Abschnitt | Alt | Neu |
| --- | --- | --- |
| 1 Technik-Vorgaben, Zeile „Grafik“ | Realistischer Stil, sehr dunkel, dynamische Beleuchtung. Im Prototyp nur Graubox | Phase 1: reine Graubox. Ab Phase 2: atmosphärischer Semi-Realismus im Cassette-Futurism-Look nach `DERELICT_ArtDirection.md` (Mid-Poly, Trim-Sheets, reduzierte PBR-Texturen, extrem kontrastreiche dynamische Beleuchtung) |
| 2 Vision, „Perspektive“ | echte 3D-Szene | echte 3D-Szene im Cassette-Futurism-Look (ab Phase 2) |
| 2 Vision, „Inspiration“ | Monstrum, Alien: Isolation, Darkwood | zusätzlich Art-Referenzen: *Alien* (1979), *Signalis*, *Routine* |
| 9 Horror-Design, „Licht“ | rote Notbeleuchtung, flackernde Lampen, Stromausfälle | strikte Licht-Hierarchie: kaltweiße Taschenlampe, rotes Notlicht, bernsteinfarbene Terminals, Gelb-Schwarz für Gefahren; Details in der Art Direction |
| 10 Systeme, „Sichtkegel“ | Shader-Overlay oder `SubViewport`-Maske | zusätzlich: drei Zonen (Lichtstrahl / Sichtkegel / außerhalb), ab Phase 2 |
| 10 Steam Deck | 40–60 FPS, FSR und Qualitätsstufen | Budgets und Qualitätsstufen aus der Art Direction, Abschnitt 6 |
| 11 Roadmap, Phase 2 | 2 Sektionen in finaler Optik | 2 Sektionen im Cassette-Futurism-Look; neuer Art-Pass vor dem Gate |
| 11 Roadmap, Phase 3/4 | – | Phase 3 baut alle Sektionen aus dem Baukasten; Phase 4 prüft das Art-Budget erneut |
| 13 Feste Entscheidungen, „Grafikstil“ | Realistisch, dunkle dynamische Beleuchtung, echtes 3D | Atmosphärischer Semi-Realismus, Cassette-Futurism, echtes 3D, kontrastreiches dynamisches Licht |
