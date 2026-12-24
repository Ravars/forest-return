shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Nutrient water: dark teal with slow drifting highlights. Kept much darker than enemy acid.
uniform vec3 deep : source_color = vec3(0.035, 0.105, 0.110);
uniform vec3 sheen : source_color = vec3(0.160, 0.360, 0.350);
uniform float flow = 0.55;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float fall = step(0.1, wp.y);
	vec2 p = vec2(wp.x * 2.2, wp.z * 1.2 - TIME * flow - fall * (wp.y * -1.4 + TIME * flow * 0.0) + fall * TIME * flow * 5.0);
	float a = n(p * 1.7 + n(p + TIME * 0.15) * 2.0);
	float band = smoothstep(0.05, 0.0, abs(a - 0.5) - 0.010) * 0.8 + smoothstep(0.70, 0.80, a) * (0.35 + 0.5 * fall);
	ALBEDO = mix(deep, sheen, band);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
