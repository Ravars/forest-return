shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Stagnant oil: near-black with a slow, thin sheen. Kept far darker than enemy acid.
uniform vec3 deep : source_color = vec3(0.055, 0.065, 0.040);
uniform vec3 sheen : source_color = vec3(0.13, 0.15, 0.075);
uniform float flow = 0.35;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(wp.x * 2.0, wp.z * 1.1 - TIME * flow - wp.y * 1.4 - TIME * flow * 4.0 * step(0.1, wp.y));
	float a = n(p * 1.6 + n(p) * 2.0); float band = smoothstep(0.05, 0.0, abs(a - 0.5) - 0.012) * 0.8 + smoothstep(0.72, 0.80, a) * 0.4;
	ALBEDO = mix(deep, sheen, band); ROUGHNESS = 0.18; SPECULAR = 0.5;
}
