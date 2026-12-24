shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Daylight behind stained glass: slow cloud shadows, a brighter band that drifts across the panes.
uniform float energy = 0.95;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float cloud = n(vec2(wp.x + wp.z, wp.y) * 0.45 + vec2(TIME * 0.10, TIME * 0.03));
	float grain = n(vec2(wp.x + wp.z, wp.y) * 14.0);
	ALBEDO = COLOR.rgb * energy * (0.55 + 0.65 * cloud + 0.16 * grain);
}
