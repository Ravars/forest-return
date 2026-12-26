shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// One sheet of flying sand over the whole arena. Around each player it thins out; the boss's water glows through it.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 eye0 = vec3(0.0);
uniform vec3 eye1 = vec3(0.0);
uniform vec3 glow_at = vec3(0.0);
uniform float glow = 0.0;
uniform float clear_radius = 4.2;
uniform vec4 sand : source_color = vec4(0.80, 0.62, 0.40, 1.0);
uniform vec4 dark : source_color = vec4(0.42, 0.29, 0.19, 1.0);
uniform vec4 water : source_color = vec4(0.45, 0.93, 1.0, 1.0);
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 dir = normalize(wp - CAMERA_POSITION_WORLD);
	vec2 g = (wp + dir * ((wp.y - 0.9) / max(-dir.y, 0.05))).xz; // what the camera sees behind the sheet
	float t = TIME;
	float cloud = n(g * 0.22 + vec2(-t * 1.5, t * 0.25)) * 0.6 + n(g * 0.55 + vec2(-t * 2.8, 0.0)) * 0.4;
	float grain = n(vec2(g.x * 0.7 - t * 11.0, g.y * 6.0 + g.x * 0.8));
	float near = min(distance(g, eye0.xz), distance(g, eye1.xz));
	float hide = smoothstep(clear_radius, clear_radius + 4.5, near + (cloud - 0.5) * 2.4);
	float d = distance(g, glow_at.xz);
	float shine = clamp(glow, 0.0, 2.0) * (exp(-d * d / 3.2) + 0.45 * exp(-d * d / 18.0)) * (0.85 + 0.15 * sin(t * 6.0));
	vec3 col = mix(dark.rgb, sand.rgb, clamp(cloud * 0.9 + grain * 0.35, 0.0, 1.0));
	ALBEDO = mix(col, water.rgb, clamp(shine, 0.0, 1.0));
	ALPHA = amount * clamp(0.10 + 0.12 * grain + hide * (0.62 + 0.24 * cloud) + shine * 0.36 * (1.0 - hide), 0.0, 0.93);
}
