shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "fx_common.gdshaderinc"
// Murky specimen fluid: dark silhouettes edge, brighter heart, slow rising bubbles.
uniform vec4 deep : source_color = vec4(0.055, 0.145, 0.135, 1.0);
uniform vec4 lit : source_color = vec4(0.150, 0.470, 0.390, 1.0);
uniform vec4 glint : source_color = vec4(0.620, 1.0, 0.880, 1.0);
varying vec3 wp;
varying float flat_top;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; flat_top = step(0.7, abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).y)); }
void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec2 p = mix(vec2(wp.x + wp.z, wp.y), wp.xz * 0.6, flat_top);
	float n = vnoise(p * vec2(1.6, 0.9) + vec2(0.0, -TIME * 0.22)) * 0.65 + vnoise(p * vec2(4.0, 2.2) + vec2(TIME * 0.1, -TIME * 0.4)) * 0.35;
	float up = smoothstep(0.4, 4.8, wp.y);
	vec3 c = mix(deep.rgb, lit.rgb, smoothstep(0.25, 0.95, face) * (0.35 + 0.75 * n) * mix(0.65, 1.15, up));
	vec2 q = p * 3.2 + vec2(0.0, -TIME * 1.1); vec2 id = floor(q); vec2 f = fract(q) - 0.5; float h = hash21(id);
	float b = length(f - (vec2(hash21(id + 2.0), hash21(id + 5.0)) - 0.5) * 0.5); float rad = 0.07 + 0.10 * h;
	c = mix(c, glint.rgb, step(0.72, h) * (1.0 - smoothstep(0.02, 0.045, abs(b - rad))) * 0.6);
	ALBEDO = c;
}
