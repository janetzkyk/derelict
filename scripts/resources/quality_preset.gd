class_name QualityPreset
extends Resource
## Grafikstufe (Niedrig/Mittel/Hoch). Wird von GameSettings auf den Viewport und vom
## EnvironmentController auf das WorldEnvironment angewendet.
## „Niedrig" ist das Steam-Deck-Ziel: kein SSAO, reduzierter Nebel, halbe Schattenauflösung, FSR.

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
