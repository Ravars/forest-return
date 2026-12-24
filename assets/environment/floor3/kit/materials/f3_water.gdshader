shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Lily water: deep blue-green with thin pale ripples; falls run downwards.
uniform vec3 deep : source_color = vec3(0.045, 0.145, 0.170);
uniform vec3 sheen : source_color = vec3(0.420, 0.640, 0.640);
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fall = step(0.50, wp.y);
	vec2 p = vec2((wp.x + wp.z * fall) * 1.6, mix(wp.z * 1.6, wp.y * 1.1 + TIME * 3.2, fall));
	float a = n(p + n(p * 1.3 + TIME * 0.12) * 1.8);
	float band = smoothstep(0.035, 0.0, abs(a - 0.5)) * 0.45 + smoothstep(0.66, 0.80, a) * (0.18 + 0.55 * fall);
	ALBEDO = mix(deep, sheen, band);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}
