# Koop-Vorbereitung: wo später RPCs hinkommen (P2-13)

Stand Phase 2. Es gibt **noch keinen Netzwerkcode**. Alles läuft über `Net.is_authority()`, das im Einzelspieler immer `true` liefert. Solo = Host ohne Clients, derselbe Code-Pfad.

Grundsatz aus der Spezifikation: Der Host simuliert Alien, Director, Stimulus und Generator. Clients senden nur Eingaben. Der Host schickt nur den Seed, jeder Client baut das Schiff selbst.

## 1. Eingaben des Spielers → `rpc_id(1, …)` (Client → Host)

Alle Aktionen laufen schon heute über `request_*`-Methoden am `Player` (`scenes/player/player.gd`). Im Koop werden genau diese Methoden `@rpc("any_peer", "call_local", "reliable")`, und der Host prüft Abstand und Zustand.

| Methode | Was der Host prüft |
| --- | --- |
| `request_interact(id)` | Interactable per `Interactable.find_by_id` (IDs statt Node-Pfade, damit sie auf allen Rechnern gleich sind), Reichweite, `can_interact`/`is_usable` |
| `request_confirm(accepted)` | Offene Rückfrage gehört zu diesem Spieler |
| `request_use_item(slot)` / `request_throw_item(slot)` / `request_drop_item(slot)` | Inventar des Spielers auf dem Host |
| `request_select_slot(slot)` / `request_toggle_flashlight()` | Nur Zustand, unkritisch (`unreliable_ordered` reicht) |
| Bewegung (`_physics_process` des Spielers) | Eingabevektor + Blickrichtung per `unreliable_ordered`; Host bewegt, `MultiplayerSynchronizer` gibt Position zurück |
| Schritt-/Sprint-Geräusche | Entstehen auf dem Host aus der Bewegung, nicht vom Client gemeldet |

## 2. Nur auf dem Host (schon heute mit `Net.is_authority()` abgesichert)

| Stelle | Datei |
| --- | --- |
| Alien-KI, Sicht, Fangen | `scenes/enemies/alien/alien.gd` (`_physics_process`, `think`) |
| Reize auswerten | `scripts/autoloads/stimulus_bus.gd` (`emit_stimulus`) |
| Director (Spannung, Hinweise) | `scripts/autoloads/director.gd` |
| Strom umleiten | `scripts/autoloads/power_grid.gd` (`set_powered`), `scenes/interactables/power_console.gd` |
| Fluchtschritte, Countdown, Sieg | `scenes/escape/escape_manager.gd` |
| Item- und Dokumentverteilung | `scenes/levels/slice/slice_level.gd` (`_after_build`) |

## 3. Host → Clients (Zustand verteilen)

| Was | Wie |
| --- | --- |
| Seed beim Start | einmal `rpc("start_run", seed)`; jeder Client baut Layout, Licht, Decals selbst (alles aus `RunState.make_rng(salt)`) |
| Item-Verteilung | Ergebnis von `_distribute_items` als Liste `(item_id, spawnpoint)` schicken, **oder** Clients rechnen mit gleichem Seed nach (deterministisch, Salt 211/307) |
| Alien Position/Rotation/Zustand | `MultiplayerSynchronizer` auf `Alien` (`position`, `rotation`, `state_machine.current_name`); Beine/Kopf rechnet jeder Client selbst (ProceduralRig ist rein visuell) |
| Türen | `Door.open_door/close_door` als `@rpc("authority", "call_local", "reliable")` |
| Strom | `PowerGrid.power_changed` → `rpc("apply_power", section, powered)` |
| Fluchtschritte / Countdown | `EscapeManager.step_completed` und `countdown_started` als RPC; Countdown läuft lokal weiter |
| Aufheben/Verbrauchen | Pickup verschwinden lassen per RPC, Inventar je Spieler auf dem Host |
| Tod eines Spielers | `rpc_id(peer, "play_jumpscare")` **nur an den Gefangenen** (Spezifikation: nur er sieht den Jumpscare) |

## 4. Rein lokal (kein Netz)

HUD, Dokumentansicht (pausiert nicht, auch im Koop ok), Einstellungen, Archiv (`user://archive.cfg`), Audio-Dämpfung, Hall, Sichtkegel, Jumpscare-Effekte, Playtest-Log.

## 5. Offene Punkte

- **Pausenmenü:** pausiert heute den Baum. Im Koop darf es nicht pausieren (nur Overlay). # ANNAHME
- **Proximity-Voice** soll als Geräusch in den `StimulusBus`: Client meldet Lautstärke per `unreliable` an den Host, Host ruft `emit_sound`.
- **Director** misst heute einen Spieler; im Koop Spannung pro Spieler oder Maximum (Designfrage).
- **`StimulusBus.noise_factor_at`** (Maschinenraum dämpft) gilt auf dem Host, passt also automatisch.
