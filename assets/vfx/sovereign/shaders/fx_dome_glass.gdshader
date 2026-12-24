shader_type spatial;
render_mode cull_back, depth_draw_never;
// Conservatory glass: clear in the middle, bright at the rim. `cracks` opens white fractures filled with sap light.
uniform float cracks = 0.0;
uniform float heat = 0.0;
uniform vec4 tint : source_color = vec4(0.72, 1.0, 0.90, 1.0);
varying vec3 local;
vec2 cell(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
void vertex() { local = VERTEX; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float streak = smoothstep(0.93, 1.0, sin(atan(local.z, local.x) * 3.0 + local.y * 1.4));
	vec2 q = vec2(atan(local.z, local.x) * 2.2, local.y * 3.4);
	vec2 i = floor(q);
	float d1 = 8.0; float d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + cell(i + g) - fract(q));
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	float web = d2 - d1;
	float line = (1.0 - smoothstep(0.0, 0.055, web)) * step(0.001, cracks) * smoothstep(1.0 - cracks, 1.15 - cracks, cell(i + 7.0).x + 0.25);
	float glow = (1.0 - smoothstep(0.0, 0.22, web)) * cracks * 0.35;
	vec3 sap = mix(vec3(0.30, 1.0, 0.45), vec3(1.0, 0.55, 0.15), heat);
	ALBEDO = mix(tint.rgb, vec3(1.0), line);
	EMISSION = sap * glow + vec3(0.9) * line + tint.rgb * f * 0.35;
	ROUGHNESS = 0.05;
	ALPHA = clamp(0.07 + f * 0.55 + streak * 0.10 + glow * 0.6 + line * 0.9, 0.0, 1.0);
}
