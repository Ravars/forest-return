shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Living sap strand on a cylinder of radius 1 and height 1. Y runs along the strand, +Z is up.
// Thick pulses and arrowheads travel towards the far end. Opaque, so it costs no blending.
uniform vec4 deep : source_color = vec4(0.075, 0.560, 0.420, 1.0);
uniform vec4 color : source_color = vec4(0.302, 1.0, 0.745, 1.0);
uniform float span = 4.0; // Metres from one end to the other.
uniform float reach = 1.0; // Part of the span the strand covers now.
uniform float radius = 0.07;
uniform float sag = 0.35;
uniform float loose = 0.0; // 1 = the far end is free and whips about.
uniform float whip = 0.0;
varying float along;
varying float pulse;
void vertex() {
	float s = VERTEX.y + 0.5;
	along = s * reach * span;
	pulse = pow(0.5 + 0.5 * sin((along * 0.75 - TIME * 1.7) * TAU), 5.0) * (1.0 - loose);
	float held = 4.0 * s * (1.0 - s);
	float env = mix(held, s * s * 1.6, loose);
	float r = radius * (0.62 + 0.85 * pulse + 0.12 * sin(along * 9.0 + TIME * 6.0));
	r *= mix(1.0 + 0.9 * smoothstep(0.90, 1.0, s), 1.0 - 0.75 * s, loose);
	vec2 off = vec2(sin(along * 2.6 - TIME * 4.0), cos(along * 2.1 - TIME * 3.1)) * 0.07 * held * (1.0 - loose);
	off += vec2(sin(s * 7.0 - whip * 16.0), cos(s * 5.0 - whip * 13.0)) * env * whip;
	off.y -= sag * env;
	VERTEX = vec3(VERTEX.x * r + off.x, along, VERTEX.z * r + off.y);
}
void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float arrow = step(0.60, fract(along * 1.5 - TIME * 3.4 + (1.0 - face) * 0.45));
	vec3 c = mix(deep.rgb, color.rgb, clamp(arrow * 0.85 + pulse, 0.0, 1.0));
	c = mix(c, vec3(0.93, 1.0, 0.97), smoothstep(0.72, 0.95, face) * (0.25 + 0.75 * pulse));
	ALBEDO = mix(INK, c, step(0.40, face));
}
