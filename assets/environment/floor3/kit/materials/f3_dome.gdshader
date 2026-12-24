shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Lit glasshouse far below: a blurred garden behind glass, darker towards the rim.
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float g = n(wp.xz * 1.5) * 0.6 + n(wp.xz * 4.0) * 0.4;
	float f = abs(dot(NORMAL, VIEW));
	vec3 c = COLOR.rgb * (0.50 + 0.9 * smoothstep(0.35, 0.7, g));
	ALBEDO = c * (0.35 + 0.45 * f) + vec3(0.30, 0.42, 0.40) * pow(1.0 - f, 3.0) * 0.5;
}
