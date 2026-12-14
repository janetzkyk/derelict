class_name TestCatalog
extends RefCounted
## Katalog aller automatischen Tests: welcher Test prüft welche Systeme, welche Systeme hängen
## voneinander ab und welche Dateien gehören zu welchem System. Einzige Quelle für
##  - die Test-Runner (gezielte Auswahl per `--test=<auswahl>`),
##  - `tools/test_impact.gd` (schlägt aus `git diff` die nötigen Tests vor),
##  - die Matrix in `docs/TESTPLAN.md` (bei Änderungen hier dort nachziehen).
##
## Auswahl auf der Kommandozeile (nach `--`), bestehende Aufrufe bleiben gültig:
##   --test=all | p2 | art | restart | menu | stuck   volle Suiten wie bisher
##   --test=unit:items,doors      nur Tests, die diese Systeme direkt prüfen (`--test=items` = dasselbe)
##   --test=impact:items          dazu die Tests aller direkt abhängigen Systeme (über Ecken)
##   --test=p2.items,p1.radio     einzelne Tests per ID
##   --suite=p1|p2|art            welche Suite dieser Lauf übernimmt (eine Suite pro Prozess);
##                                ohne Angabe die erste Suite mit Treffern, der Rest wird genannt.
## Hinweis: Suite p1 läuft auf der Graubox-Karte, p2 und art auf der Slice-Karte, p3a auf dem Test-Schiff, ship auf dem generierten Schiff.

## Bisherige Aufrufe -> Suite (volle Suite, kein Filter).
const LEGACY: Dictionary = {
	"all": "p1", "restart": "restart", "p2": "p2", "stuck": "p2", "menu": "menu", "art": "art", "p3a": "p3a", "ship": "ship",
}
## Reihenfolge, in der Suiten gewählt bzw. vorgeschlagen werden.
const SUITE_ORDER: PackedStringArray = ["p1", "p2", "art", "p3a", "ship", "restart", "menu"]
## Aufruf je Suite, wenn sie komplett laufen soll.
const SUITE_FULL_ARG: Dictionary = {
	"p1": "--test=all", "p2": "--test=p2", "art": "--test=art", "p3a": "--test=p3a", "ship": "--test=ship", "restart": "--test=restart", "menu": "--test=menu",
}
## Suiten, die nur als Ganzes laufen (eigener Ablauf mit Neustarts).
const WHOLE_SUITES: PackedStringArray = ["restart", "menu", "ship"]

## Systeme (IDs) mit Kurzbeschreibung.
const SYSTEMS: Dictionary = {
	"core": "RunState/Seed, Main, project.godot (Input Map, Physik-Ebenen, Autoload-Liste)",
	"player_move": "Spielerbewegung, Gangarten, Ausdauer (player.gd)",
	"player_avatar": "Spielerfigur: Modell, Retargeting, Animationen",
	"camera": "Kamera-Rig inkl. Spind-Ansicht",
	"vision": "Sichtkegel und Sichtmaske",
	"flashlight": "Taschenlampe, Batterie",
	"stimulus": "StimulusBus, Geräusch-Reize, Wanddämpfung",
	"footsteps": "Schrittgeräusche je Untergrund, Schritt-Takt",
	"alien_ai": "Lauscher-KI: State Machine, Hören, Jagd, Stuck-Erkennung, Stimme",
	"alien_rig": "Lauscher-Modell: prozedurales Rig, Bein-IK, Merkmale",
	"navigation": "Navmesh-Bake, Erreichbarkeit",
	"doors": "Türen, Schlösser",
	"level_graybox": "Graubox-Karte und Level-Basisklasse (GrayboxLevel)",
	"level_slice": "Slice-Karte: Module, Layout, Spawnpunkte",
	"dressing": "Level-Optik: Wandmodule, Möbel, Props, Maschinenmodelle",
	"kit": "Raum-Baukasten (P3-01): Kit-Teile, Sektions-Varianten, Decal-Atlas, KitBuilder",
	"items": "Inventar, Items, Aufheben/Werfen/Ablegen",
	"hiding": "Spinde (Verstecken, Atmen, Spindprüfung)",
	"lore": "Dokumente, Archiv",
	"escape": "Fluchtroute, Konsolen, Countdown",
	"power": "PowerGrid, Strom umleiten, Sicherungen",
	"director": "Director (Spannung, Zielgebiete)",
	"audio": "Sfx-Klangbank, Ambience, Maschinenbrummen",
	"hud": "HUD, Dokumentansicht, Tastenhinweise",
	"menus": "Haupt-/Pausenmenü, SceneLoader, Ladebildschirm, Übersetzungen",
	"settings": "GameSettings, Grafikstufen, Optionen",
	"credits": "Reiter Lizenzen & Credits",
	"jumpscare": "Jumpscare",
	"post_fx": "Post-FX (Grain, Vignette, Aberration, Wackeln)",
	"run_end": "Tod, Run-Ende-Bildschirm, Neustart",
	"playtest": "Playtest-Log, Fragebogen",
	"art_palette": "Palette, Signalfarben, Materialien",
	"art_budget": "Art-Check, Budgets",
	"lights": "Raumlicht, Flackern, Notlicht, Status-Lampen",
	"cutaway": "Wand-Cutaway-Shader, Schattenkopien",
	"highlight": "Interaktions-Hervorhebung",
	"decks": "Mehrere Decks: Decks, Deck-Sicht, Schall über Decks (P3-02)",
	"ship": "Schiffskarte: Decks, Verbinder (Treppe, Aufzug, Leiter), Test-Schiff, Generator",
}

## Systeme, deren Änderung immer die vollen Suiten p1 + p2 verlangt (alles hängt daran).
const CRITICAL: PackedStringArray = ["core", "level_graybox"]

## System -> Systeme, die direkt davon abhängen ("über Ecken betroffen").
const DEPENDENTS: Dictionary = {
	"core": [],
	"player_move": ["footsteps", "stimulus", "hiding", "camera", "player_avatar"],
	"player_avatar": [],
	"camera": ["hiding", "jumpscare"],
	"vision": ["flashlight", "hiding", "cutaway"],
	"flashlight": ["vision", "items", "art_palette"],
	"stimulus": ["alien_ai", "footsteps", "items", "hiding", "escape"],
	"footsteps": ["alien_ai"],
	"alien_ai": ["director", "hiding", "run_end", "alien_rig", "jumpscare", "navigation"],
	"alien_rig": ["jumpscare", "alien_ai"],
	"navigation": ["alien_ai", "director"],
	"doors": ["navigation", "vision", "stimulus", "items", "alien_ai"],
	"level_graybox": [],
	"level_slice": ["navigation", "dressing", "items", "escape", "director", "lore", "footsteps", "lights"],
	"dressing": ["navigation", "items", "cutaway", "art_budget"],
	"kit": ["dressing", "cutaway", "art_budget"],
	"items": ["hud", "escape", "alien_ai"],
	"hiding": ["alien_ai", "camera", "vision"],
	"lore": ["escape", "hud", "menus"],
	"escape": ["run_end", "power", "playtest"],
	"power": ["escape", "lights"],
	"director": ["alien_ai"],
	"audio": ["footsteps", "alien_ai", "jumpscare", "hiding"],
	"hud": ["items", "lore", "settings"],
	"menus": ["settings", "credits", "run_end"],
	"settings": ["post_fx", "lights", "highlight", "menus", "jumpscare"],
	"credits": ["menus"],
	"jumpscare": ["run_end"],
	"post_fx": ["jumpscare"],
	"run_end": ["playtest", "menus"],
	"playtest": [],
	"art_palette": ["lights", "art_budget", "flashlight", "dressing"],
	"art_budget": [],
	"lights": ["power"],
	"cutaway": ["dressing"],
	"highlight": ["items"],
	"decks": ["stimulus", "alien_ai", "vision", "ship"],
	"ship": ["navigation", "decks"],
}

## Tests: ID -> {suite, fn (Testfunktion im Runner), systems (direkt geprüft)}.
## Reihenfolge innerhalb einer Suite = Reihenfolge im Runner.
const TESTS: Dictionary = {
	# Suite p1 (scripts/debug/test_runner.gd, Graubox)
	"p1.seed": {"suite": "p1", "fn": "_test_seed", "systems": ["core"]},
	"p1.movement": {"suite": "p1", "fn": "_test_movement", "systems": ["player_move"]},
	"p1.vision": {"suite": "p1", "fn": "_test_vision", "systems": ["vision", "flashlight"]},
	"p1.door_walk": {"suite": "p1", "fn": "_test_door_walk", "systems": ["vision", "doors"]},
	"p1.navigation": {"suite": "p1", "fn": "_test_navigation", "systems": ["navigation", "doors", "level_graybox"]},
	"p1.stimulus": {"suite": "p1", "fn": "_test_stimulus", "systems": ["stimulus", "player_move"]},
	"p1.listener": {"suite": "p1", "fn": "_test_listener", "systems": ["alien_ai", "stimulus"]},
	"p1.radio": {"suite": "p1", "fn": "_test_radio", "systems": ["items", "alien_ai"]},
	"p1.bottle": {"suite": "p1", "fn": "_test_bottle", "systems": ["items", "stimulus"]},
	"p1.locker": {"suite": "p1", "fn": "_test_locker", "systems": ["hiding", "alien_ai", "camera"]},
	"p1.catch": {"suite": "p1", "fn": "_test_catch", "systems": ["alien_ai", "run_end"]},
	# Suite p2 (scripts/debug/test_runner_p2.gd, Slice)
	"p2.layout": {"suite": "p2", "fn": "_test_layout", "systems": ["level_slice", "power"]},
	"p2.seed_distribution": {"suite": "p2", "fn": "_test_seed_distribution", "systems": ["level_slice", "items", "core"]},
	"p2.reachability": {"suite": "p2", "fn": "_test_reachability", "systems": ["navigation", "level_slice", "doors"]},
	"p2.machine_noise": {"suite": "p2", "fn": "_test_machine_noise", "systems": ["stimulus", "audio"]},
	"p2.footsteps": {"suite": "p2", "fn": "_test_footsteps", "systems": ["footsteps", "stimulus", "player_move"]},
	"p2.items": {"suite": "p2", "fn": "_test_items", "systems": ["items", "flashlight", "doors", "hud"]},
	"p2.documents": {"suite": "p2", "fn": "_test_documents", "systems": ["lore", "hud"]},
	"p2.escape_and_power": {"suite": "p2", "fn": "_test_escape_and_power", "systems": ["escape", "power", "run_end", "playtest"]},
	"p2.director": {"suite": "p2", "fn": "_test_director", "systems": ["director", "alien_ai"]},
	"p2.settings_and_menus": {"suite": "p2", "fn": "_test_settings_and_menus", "systems": ["settings", "menus", "hud"]},
	"p2.credits": {"suite": "p2", "fn": "_test_credits", "systems": ["credits", "menus"]},
	"p2.jumpscare": {"suite": "p2", "fn": "_test_jumpscare", "systems": ["jumpscare", "run_end", "settings"]},
	"p2.procedural_rig": {"suite": "p2", "fn": "_test_procedural_rig", "systems": ["alien_rig"]},
	"p2.alien_unstuck": {"suite": "p2", "fn": "_test_alien_unstuck", "systems": ["alien_ai", "navigation", "dressing"]},
	"p2.demo_pass": {"suite": "p2", "fn": "_test_demo_pass", "systems": ["dressing", "audio", "player_avatar", "alien_ai"]},
	"p2.back_to_menu": {"suite": "p2", "fn": "_test_back_to_menu", "systems": ["menus", "director"]},
	# Suite art (scripts/debug/test_runner_art.gd, Slice)
	"art.art_check": {"suite": "art", "fn": "_test_art_check", "systems": ["art_budget"]},
	"art.palette": {"suite": "art", "fn": "_test_palette", "systems": ["art_palette", "lights"]},
	"art.flashlight": {"suite": "art", "fn": "_test_flashlight", "systems": ["flashlight", "art_palette"]},
	"art.quality": {"suite": "art", "fn": "_test_quality", "systems": ["settings"]},
	"art.flicker": {"suite": "art", "fn": "_test_flicker", "systems": ["lights", "settings"]},
	"art.post_fx": {"suite": "art", "fn": "_test_post_fx", "systems": ["post_fx", "settings"]},
	"art.power_lights": {"suite": "art", "fn": "_test_power_lights", "systems": ["power", "lights"]},
	"art.shadow_proxies": {"suite": "art", "fn": "_test_shadow_proxies", "systems": ["cutaway", "dressing"]},
	"art.colors": {"suite": "art", "fn": "_test_colors", "systems": ["art_palette", "lights"]},
	"art.room_materials": {"suite": "art", "fn": "_test_room_materials", "systems": ["art_budget", "dressing"]},
	"art.listener": {"suite": "art", "fn": "_test_listener", "systems": ["alien_rig"]},
	"art.highlight": {"suite": "art", "fn": "_test_highlight", "systems": ["highlight", "settings"]},
	"art.kit": {"suite": "art", "fn": "_test_kit", "systems": ["kit", "art_budget", "navigation"]},
	# Suite p3a (scripts/debug/test_runner_p3a.gd, Test-Schiff; Generator ohne Bauen)
	"p3a.generator_determinism": {"suite": "p3a", "fn": "_test_generator_determinism", "systems": ["ship"]},
	"p3a.generator_seeds": {"suite": "p3a", "fn": "_test_generator_seeds", "systems": ["ship"]},
	"p3a.distribution_seeds": {"suite": "p3a", "fn": "_test_distribution_seeds", "systems": ["ship", "items"]},
	"p3a.deck_layout": {"suite": "p3a", "fn": "_test_deck_layout", "systems": ["ship", "decks"]},
	"p3a.deck_reachability": {"suite": "p3a", "fn": "_test_deck_reachability", "systems": ["ship", "navigation"]},
	"p3a.alien_stairs": {"suite": "p3a", "fn": "_test_alien_stairs", "systems": ["ship", "alien_ai", "navigation"]},
	"p3a.player_connectors": {"suite": "p3a", "fn": "_test_player_connectors", "systems": ["ship", "decks", "player_move", "power"]},
	"p3a.deck_sound": {"suite": "p3a", "fn": "_test_deck_sound", "systems": ["decks", "stimulus", "alien_ai"]},
	"p3a.door_types": {"suite": "p3a", "fn": "_test_door_types", "systems": ["doors", "items", "alien_ai", "navigation"]},
	"p3a.power_v2": {"suite": "p3a", "fn": "_test_power_v2", "systems": ["power", "lights", "decks"]},
	"p3a.health_hazards": {"suite": "p3a", "fn": "_test_health_hazards", "systems": ["player_move", "items", "run_end", "playtest"]},
	"p3a.body_feedback": {"suite": "p3a", "fn": "_test_body_feedback", "systems": ["post_fx", "hud", "player_move", "settings"]},
	"p3a.hiding_kinds": {"suite": "p3a", "fn": "_test_hiding_kinds", "systems": ["hiding", "alien_ai", "input"]},
	"p3a.module_variants": {"suite": "p3a", "fn": "_test_module_variants", "systems": ["ship", "hiding"]},
	"p3a.sections_p311": {"suite": "p3a", "fn": "_test_sections_p311", "systems": ["vision", "player_move", "audio", "ship"]},
	"p3a.life_support_seal": {"suite": "p3a", "fn": "_test_life_support_seal", "systems": ["doors", "power", "navigation"]},
	# Generiertes Schiff (--map=ship), läuft nur als Ganzes
	"ship.generated": {"suite": "ship", "fn": "", "systems": ["ship", "navigation", "decks"]},
	# Eigene Abläufe mit Neustarts, laufen nur als Ganzes
	"restart.memory": {"suite": "restart", "fn": "", "systems": ["run_end", "core", "level_graybox"]},
	"menu.back_to_menu": {"suite": "menu", "fn": "", "systems": ["menus"]},
}

## Datei -> Systeme. Präfix-Regeln (res://-relativ, ohne "res://"), die längste passende gewinnt.
## Ein Eintrag "suite:<name>" verlangt die ganze Suite (Änderung am Runner selbst).
## Leere Liste = kein Test nötig (Doku, Werkzeuge, Rohpakete).
const FILE_RULES: Dictionary = {
	"project.godot": ["core"],
	"export_presets.cfg": [],
	"scenes/main/main.gd": ["core"],
	"scenes/main/main.tscn": ["core"],
	"scenes/main/environment_controller.gd": ["settings", "lights"],
	"scripts/autoloads/run_state.gd": ["core", "run_end"],
	"scripts/autoloads/stimulus_bus.gd": ["stimulus"],
	"scripts/core/stimulus.gd": ["stimulus"],
	"scripts/autoloads/director.gd": ["director"],
	"scripts/autoloads/game_settings.gd": ["settings"],
	"scripts/autoloads/net.gd": ["core"],
	"scripts/autoloads/power_grid.gd": ["power"],
	"scripts/autoloads/scene_loader.gd": ["menus"],
	"scripts/core/sfx.gd": ["audio"],
	"scripts/core/graybox_materials.gd": ["level_graybox"],
	"scripts/core/load_timer.gd": ["menus"],
	"scenes/player/player.gd": ["player_move"],
	"scenes/player/player.tscn": ["player_move"],
	"scenes/player/player_avatar.gd": ["player_avatar"],
	"scenes/player/camera_rig.gd": ["camera"],
	"scenes/player/vision_cone.gd": ["vision"],
	"scenes/player/flashlight_style.gd": ["flashlight"],
	"scenes/player/inventory.gd": ["items"],
	"scenes/player/proximity_audio.gd": ["audio"],
	"scenes/enemies/alien/procedural_rig.gd": ["alien_rig"],
	"scenes/enemies/alien/spider_leg_ik.gd": ["alien_rig"],
	"scenes/enemies/alien/listener_features.gd": ["alien_rig"],
	"scenes/enemies/alien/": ["alien_ai"],
	"resources/aliens/": ["alien_ai"],
	"assets/models/lauscher/": ["alien_rig"],
	"scenes/interactables/door.": ["doors"],
	"scenes/interactables/hiding_spot.": ["hiding"],
	"scenes/interactables/item_pickup.": ["items"],
	"scenes/interactables/document_pickup.": ["lore"],
	"scenes/interactables/fuse_box.": ["power", "escape"],
	"scenes/interactables/power_console.": ["power", "escape"],
	"scenes/interactables/section_fuse_box.": ["power"],
	"scenes/interactables/life_support_console.": ["doors", "power"],
	"scenes/interactables/seal_selector.": ["doors", "power"],
	"scripts/interactables/": ["items", "doors", "hiding"],
	"scenes/items/": ["items"],
	"scripts/items/flashlight_logic.gd": ["flashlight", "items"],
	"scripts/items/battery_logic.gd": ["flashlight", "items"],
	"scripts/items/": ["items"],
	"resources/items/": ["items"],
	"scripts/resources/item_data.gd": ["items"],
	"scenes/levels/graybox_level.gd": ["level_graybox"],
	"scenes/levels/modules/": ["level_slice", "ship"],
	"scenes/levels/modules/connectors/": ["ship"],
	"scenes/levels/modules/deck_connector.gd": ["ship"],
	"scenes/levels/ship/": ["ship"],
	"scripts/levels/module_factory.gd": ["ship"],
	"scripts/levels/ship_generator.gd": ["ship"],
	"scripts/levels/content_distributor.gd": ["ship", "items"],
	"scripts/resources/hiding_spot_data.gd": ["hiding", "alien_ai"],
	"resources/hiding/": ["hiding", "alien_ai"],
	"tools/module_variants.gd": ["ship"],
	"scripts/components/health_component.gd": ["player_move", "run_end"],
	"scenes/hazards/hazard_zone.": ["player_move", "ship"],
	"scenes/hazards/eva_zone.": ["player_move", "audio", "ship"],
	"scenes/props/vegetation_patch.": ["vision", "ship"],
	"assets/shaders/vegetation.": ["cutaway"],
	"scenes/interactables/ship_map_terminal.": ["ship", "hud"],
	"scenes/ui/ship_map/": ["ship", "hud"],
	"scripts/resources/hazard_data.gd": ["player_move", "ship"],
	"scripts/items/suit_logic.gd": ["items", "player_move"],
	"resources/hazards/": ["player_move", "ship"],
	"scripts/resources/distribution_rules.gd": ["ship", "items"],
	"scripts/resources/escape_requirement.gd": ["ship", "escape"],
	"scripts/resources/ship_blueprint.gd": ["ship"],
	"scripts/resources/section_definition.gd": ["ship"],
	"resources/ship/": ["ship"],
	"scripts/resources/ship_deck.gd": ["ship"],
	"scripts/resources/ship_deck_plan.gd": ["ship"],
	"scripts/core/decks.gd": ["decks"],
	"scenes/levels/slice/slice_dressing.gd": ["dressing"],
	"scenes/levels/slice/kit_builder.gd": ["kit"],
	"scripts/resources/kit_part.gd": ["kit"],
	"scripts/resources/kit_style.gd": ["kit"],
	"scripts/resources/kit_library.gd": ["kit"],
	"scripts/resources/decal_atlas.gd": ["kit"],
	"resources/art/kit/": ["kit"],
	"tools/kit_build.gd": ["kit"],
	"assets/models/derelict/kit/": ["kit"],
	"assets/decals/decal_atlas.png": ["kit"],
	"scenes/levels/slice/slice_art.gd": ["dressing", "art_palette", "lights"],
	"scenes/levels/slice/": ["level_slice"],
	"scripts/resources/level_layout.gd": ["level_slice"],
	"scripts/resources/level_dressing.gd": ["dressing"],
	"scripts/resources/level_theme.gd": ["dressing"],
	"scripts/resources/prop_definition.gd": ["dressing"],
	"scripts/levels/prop_fitter.gd": ["dressing"],
	"scripts/levels/flicker_light.gd": ["lights"],
	"resources/levels/graybox_layout.tres": ["level_graybox"],
	"resources/levels/slice_dressing.tres": ["dressing"],
	"resources/levels/": ["level_slice"],
	"scenes/props/": ["dressing"],
	"scenes/props/machine_hum.gd": ["audio", "stimulus"],
	"assets/models/derelict/": ["dressing"],
	"assets/models/player/": ["player_avatar"],
	"resources/art/retarget/": ["player_avatar"],
	"scripts/resources/footstep_surface.gd": ["footsteps"],
	"scripts/resources/footstep_surface_map.gd": ["footsteps"],
	"resources/audio/footsteps/": ["footsteps"],
	"assets/audio/sfx/player_step": ["footsteps", "audio"],
	"assets/audio/": ["audio"],
	"resources/audio/": ["audio"],
	"scenes/audio/": ["audio"],
	"scenes/escape/": ["escape"],
	"scripts/resources/escape_route.gd": ["escape"],
	"scripts/resources/escape_step.gd": ["escape"],
	"resources/escapes/": ["escape"],
	"scripts/lore/": ["lore"],
	"scripts/resources/lore_document.gd": ["lore"],
	"scripts/resources/lore_library.gd": ["lore"],
	"resources/lore/": ["lore"],
	"scenes/ui/hud.": ["hud"],
	"scenes/ui/death_screen.": ["run_end"],
	"scenes/ui/credits/": ["credits"],
	"resources/credits/": ["credits"],
	"scenes/ui/settings_panel.": ["settings", "menus"],
	"scenes/ui/": ["menus"],
	"resources/ui/": ["menus", "hud"],
	"assets/localization/": ["menus", "hud"],
	"assets/fonts/": ["menus", "hud"],
	"scripts/resources/quality_preset.gd": ["settings"],
	"resources/quality/": ["settings"],
	"scenes/fx/jumpscare.": ["jumpscare"],
	"scenes/fx/post_fx.": ["post_fx"],
	"scenes/fx/interaction_highlight.": ["highlight"],
	"scenes/playtest/": ["playtest"],
	"scenes/debug/": [],
	"scripts/art/art_check.gd": ["art_budget"],
	"scripts/resources/art_budgets.gd": ["art_budget"],
	"resources/art/budgets.tres": ["art_budget"],
	"scripts/art/status_lamp.gd": ["lights"],
	"scripts/art/proc_mesh.gd": ["dressing"],
	"scripts/art/palette_remap.gd": ["art_palette"],
	"scripts/resources/art_palette.gd": ["art_palette"],
	"resources/art/": ["art_palette"],
	"assets/materials/": ["art_palette"],
	"assets/decals/": ["dressing"],
	"assets/shaders/wall_cutaway.gdshader": ["cutaway"],
	"assets/shaders/palette_surface": ["cutaway", "art_palette"],
	"assets/shaders/ship_surface.gdshader": ["cutaway", "art_palette"],
	"assets/shaders/vision_mask.gdshader": ["vision"],
	"assets/shaders/flashlight_beam.gdshader": ["flashlight", "settings"],
	"assets/shaders/post_fx.gdshader": ["post_fx"],
	"assets/shaders/jumpscare_distort.gdshader": ["jumpscare"],
	"assets/shaders/interaction_outline.gdshader": ["highlight"],
	"assets/shaders/pickup_highlight.gdshader": ["highlight"],
	"assets/shaders/locker_": ["hiding", "camera"],
	"assets/shaders/menu_glow.gdshader": ["menus"],
	"assets/shaders/": ["art_palette"],
	"assets/LICENSES.md": ["credits"],
	"scripts/debug/test_runner.gd": ["suite:p1"],
	"scripts/debug/test_runner_p2.gd": ["suite:p2"],
	"scripts/debug/test_runner_art.gd": ["suite:art"],
	"scripts/debug/test_runner_p3a.gd": ["suite:p3a", "suite:ship"],
	"scripts/debug/test_catalog.gd": ["suite:p1", "suite:p2", "suite:art", "suite:p3a"],
	"scripts/debug/": [],
	"tools/": [],
	"docs/": [],
	"screenshots/": [],
	"build/": [],
	"INFO.md": [],
	"README.md": [],
}


# --- Auflösen einer Auswahl -------------------------------------------------------------

## Test-IDs zu einem Auswahl-Text wie "unit:items,doors", "impact:items", "p2.items".
## Unbekannte Namen landen in `unknown`.
static func resolve(selector: String, unknown: Array[String] = []) -> Array[String]:
	var mode: String = "unit"
	var body: String = selector
	if selector.begins_with("unit:") or selector.begins_with("impact:"):
		mode = selector.get_slice(":", 0)
		body = selector.substr(mode.length() + 1)
	var systems: Array[String] = []
	var ids: Array[String] = []
	for raw: String in body.split(",", false):
		var token: String = raw.strip_edges()
		if TESTS.has(token):
			ids.append(token)
		elif SYSTEMS.has(token):
			systems.append(token)
		else:
			unknown.append(token)
	if mode == "impact":
		systems = affected_systems(systems)
	for id: String in tests_for_systems(systems):
		if not ids.has(id):
			ids.append(id)
	return _sorted(ids)


## Die Systeme selbst plus ihre direkt abhängigen Systeme.
static func affected_systems(systems: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for s: String in systems:
		if not out.has(s):
			out.append(s)
		for d: Variant in DEPENDENTS.get(s, []):
			if not out.has(String(d)):
				out.append(String(d))
	return out


## Alle Tests, die mindestens eines der Systeme direkt prüfen.
static func tests_for_systems(systems: Array[String]) -> Array[String]:
	var ids: Array[String] = []
	for id: String in TESTS:
		for s: Variant in TESTS[id]["systems"]:
			if systems.has(String(s)):
				ids.append(id)
				break
	return ids


## Suiten, in denen die Tests liegen (in SUITE_ORDER).
static func suites_of(ids: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for suite: String in SUITE_ORDER:
		for id: String in ids:
			if TESTS[id]["suite"] == suite:
				out.append(suite)
				break
	return out


static func _sorted(ids: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for id: String in TESTS:
		if ids.has(id):
			out.append(id)
	return out


# --- Kommandozeile ----------------------------------------------------------------------

## Wert von --test=… bzw. "" ohne Testlauf.
static func test_arg() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--test="):
			return arg.get_slice("=", 1)
	return ""


static func is_legacy(selector: String) -> bool:
	return LEGACY.has(selector)


## Suite dieses Prozesses: "p1", "p2", "art", "p3a", "restart", "menu" oder "" ohne Testlauf.
static func current_suite() -> String:
	var selector: String = test_arg()
	if selector.is_empty():
		return ""
	if LEGACY.has(selector):
		return String(LEGACY[selector])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--suite="):
			return arg.get_slice("=", 1)
	var suites: Array[String] = suites_of(resolve(selector))
	return suites[0] if not suites.is_empty() else "p1"


## Testfunktionen, die der Runner der Suite ausführen soll. Leer = volle Suite (kein Filter).
static func selected_functions(suite: String) -> Array[String]:
	var selector: String = test_arg()
	if selector.is_empty() or LEGACY.has(selector):
		return []
	var unknown: Array[String] = []
	var ids: Array[String] = resolve(selector, unknown)
	if not unknown.is_empty():
		push_warning("TestCatalog: unbekannte Namen in --test=%s: %s" % [selector, ", ".join(unknown)])
	var fns: Array[String] = []
	var others: Array[String] = []
	for id: String in ids:
		if TESTS[id]["suite"] == suite:
			fns.append(String(TESTS[id]["fn"]))
		elif not others.has(String(TESTS[id]["suite"])):
			others.append(String(TESTS[id]["suite"]))
	print("Auswahl %s (Suite %s): %s" % [selector, suite, ", ".join(fns) if not fns.is_empty() else "keine Tests"])
	for other: String in others:
		print("  Weitere Treffer in Suite %s: %s" % [other, command_for(other, selector)])
	if fns.is_empty():
		fns.append("<none>")
	return fns


## Aufruf-Argumente für eine Suite und Auswahl.
static func command_for(suite: String, selector: String) -> String:
	if WHOLE_SUITES.has(suite):
		return String(SUITE_FULL_ARG[suite])
	return "--test=%s --suite=%s" % [selector, suite]


# --- Dateien -> Systeme ------------------------------------------------------------------

## Systeme bzw. "suite:<name>" für eine Datei (Pfad relativ zum Projekt, "/" als Trenner).
## null = keine Regel gefunden (unbekannte Datei).
static func systems_for_file(path: String) -> Variant:
	var p: String = path.trim_prefix("res://").replace("\\", "/")
	if p.ends_with(".import") or p.ends_with(".uid"):
		p = p.get_basename() if p.ends_with(".import") else p.trim_suffix(".uid")
	var best: String = ""
	for prefix: String in FILE_RULES:
		if p.begins_with(prefix) and prefix.length() > best.length():
			best = prefix
	if best.is_empty():
		return null
	return FILE_RULES[best]
