class_name QualityPreset
extends Resource
## Grafikstufe (Niedrig/Mittel/Hoch). Wird von GameSettings auf den Viewport und vom
## EnvironmentController auf das WorldEnvironment angewendet.
## Werte nach Art Direction 6.3/6.4 (AP-07). „Niedrig" ist das Steam-Deck-Ziel (Standard dort):
## 75 % + FSR 1 + FXAA, kein SSAO, kein Nebel (Lichtkegel-Mesh statt Nebelstrahl), Atlas 2048.

@export var display_name: StringName = &"QUALITY_HIGH"
@export_range(0.5, 1.0, 0.05) var render_scale: float = 1.0
@export var use_fsr: bool = false
@export var msaa: Viewport.MSAA = Viewport.MSAA_2X
## Kantenlänge des Schattenatlas in Pixeln.
@export var shadow_size: int = 4096
@export var ssao_enabled: bool = true
@export var volumetric_fog_enabled: bool = true
## Faktor auf die Nebeldichte des Basis-Environments.
@export_range(0.0, 2.0, 0.05) var fog_density_factor: float = 1.0
@export var glow_enabled: bool = true
@export var reflection_probes: bool = true
## Kantenglättung im Bildraum (FXAA auf Niedrig/Mittel).
@export var screen_space_aa: Viewport.ScreenSpaceAA = Viewport.SCREEN_SPACE_AA_DISABLED
## Temporale Kantenglättung (Hoch).
@export var use_taa: bool = false
## Weiche Schatten: Filterqualität (Niedrig = weich, niedrigste Qualität).
@export var soft_shadow_quality: RenderingServer.ShadowQuality = RenderingServer.SHADOW_QUALITY_SOFT_HIGH
## Budget: gleichzeitig sichtbare schattenwerfende Lichter (Taschenlampe eingeschlossen).
@export var max_shadow_lights: int = 6
## Budget: dynamische Lichter ohne Schatten pro Raum.
@export var max_lights_per_room: int = 24
## Auflösung des volumetrischen Nebels (Godot-Standard 64 × 64).
@export var fog_volume_size: int = 64
@export var fog_volume_depth: int = 64
## Faktor auf die Glow-Stärke („reduziert" auf Niedrig).
@export_range(0.0, 1.0, 0.05) var glow_factor: float = 1.0
## Sichtbarer Taschenlampen-Strahl: additiver Lichtkegel-Mesh statt Nebel.
@export var beam_mesh: bool = false
## Normal-Maps der CC0-Texturen auf Wänden und Böden (aus auf Niedrig/Steam Deck, spart Bandbreite).
@export var surface_normal_maps: bool = true
## Budget: sichtbare Draw Calls und Dreiecke (AP-10, Bench).
@export var max_draw_calls: int = 1000
@export var max_primitives: int = 250000
