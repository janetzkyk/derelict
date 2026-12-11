shader_type spatial;
// Wie palette_surface.gdshader, aber mit Wand-Cutaway (Wandverkleidung aus dem Kit): gleiche
// Schnittregeln wie ship_surface.gdshader, Rückseiten werden zum dunklen Schnittdeckel.

render_mode cull_disabled;
#define CUTAWAY
#define CUT_DISCARD_BACK
#include "res://assets/shaders/palette_surface.gdshaderinc"
