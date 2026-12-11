shader_type spatial;
// Dezente bernsteinfarbene Kontur um benutzbare Objekte in Reichweite (Art Direction 5.5,
// Option „Interaktions-Hervorhebung"). Invertierte Hülle: Rückseiten, entlang der Normalen
// aufgebläht, unbeleuchtet in der Signalfarbe Bernstein.

render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

global uniform vec4 signal_amber;

// Konturbreite in Metern (unabhängig von der Skalierung des Objekts).
uniform float width = 0.025;
// Helligkeit relativ zur Signalfarbe (dezent halten, Glow-Schwelle nicht überschreiten).
uniform float strength = 0.55;

void vertex() {
	float s = max(length(MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX += NORMAL * width / s;
}

void fragment() {
	ALBEDO = signal_amber.rgb * strength;
}
