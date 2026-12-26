shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The painted sky: flat poster paint, brush strokes, dust near the ground. It is paint, so it never moves.
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(wp.x + wp.z, wp.y);
	float brush = n(p * vec2(2.2, 26.0)) * 0.6 + n(p * vec2(5.0, 60.0)) * 0.4;
	float worn = n(p * 3.1);
	ALBEDO = COLOR.rgb * (0.66 + 0.16 * brush + 0.10 * worn);
}
