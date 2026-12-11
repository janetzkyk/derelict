shader_type spatial;
// Kitbash-Materialien auf die Palette der Art Direction umgestellt (Abschnitt 3.4):
// Albedo entsättigt und in den Farbton eines Grundmaterials gefärbt (Helligkeit bleibt),
// Albedo begrenzt auf #1A1A1A..#C8C8C8, Leuchtflächen nur noch in einer Signalfarbe.
// Code: palette_surface.gdshaderinc (gemeinsam mit der geschnittenen Variante).

#include "res://assets/shaders/palette_surface.gdshaderinc"
