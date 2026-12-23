shader_type spatial;
render_mode unshaded, shadows_disabled;
// Banked coals: dark lumps with glowing cracks. `heat` 0 is ash, 1 is white-hot.
uniform float heat = 0.2;
uniform float scale = 2.6;
varying vec3 at;
void vertex() { at = VERTEX; }
vec2 hash2(vec2 p) { p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p) * 43758.5453); }
void fragment() {
	vec2 p = (at.xz + at.yy * vec2(0.35, 1.0)) * scale;
	vec2 cell = floor(p); vec2 f = fract(p); float d1 = 8.0; float d2 = 8.0; float id = 0.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 o = hash2(cell + g); float d = length(g + o * 0.85 - f);
		if (d < d1) { d2 = d1; d1 = d; id = o.x; } else if (d < d2) { d2 = d; }
	} }
	float breathe = 0.5 + 0.5 * sin(TIME * (1.4 + heat * 3.0) + id * 6.283);
	float h = (1.0 - smoothstep(0.0, 0.34, d2 - d1)) * 0.55 + heat * (0.62 + 0.22 * breathe) + (id - 0.5) * 0.22 * heat;
	h *= smoothstep(0.0, 0.10, heat);
	vec3 c = mix(vec3(0.014, 0.011, 0.010) * (0.7 + id), vec3(0.30, 0.024, 0.003), smoothstep(0.40, 0.48, h));
	c = mix(c, vec3(0.95, 0.13, 0.005), smoothstep(0.60, 0.66, h));
	c = mix(c, vec3(1.0, 0.45, 0.04), smoothstep(0.80, 0.86, h));
	ALBEDO = mix(c, vec3(1.0, 0.86, 0.45), smoothstep(1.02, 1.10, h));
}
