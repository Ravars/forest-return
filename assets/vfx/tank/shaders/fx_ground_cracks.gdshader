shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Jagged glowing fissures radiating from the centre. `reach` grows them, `cool` burns them out.
// half_angle (radians) limits them to a cone around local -Z; use PI for a full circle.
uniform vec4 color : source_color = vec4(0.30, 1.0, 0.20, 1.0);
uniform vec4 core : source_color = vec4(0.90, 1.0, 0.85, 1.0);
uniform float half_angle = 3.1416;
uniform float rays = 8.0;
uniform float reach = 0.0;
uniform float cool = 0.0;
uniform float seed = 0.0;
// Signed distance-ish value to the nearest fissure of one ray set.
float fissure(float a, float r, float count, float salt, float wobble) {
	float cell = TAU / count; float id = floor(a / cell);
	float c = (id + 0.5 + (hash21(vec2(id, salt + seed)) - 0.5) * 0.55) * cell;
	float zig = (vnoise(vec2(r * 9.0, id * 7.3 + salt + seed)) - 0.5) * wobble;
	return abs(a - c - zig) * r;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.x, -p.y);
	float len = reach * (0.55 + 0.45 * vnoise(vec2(a * 3.0, seed)));
	float taper = clamp(1.0 - r / max(len, 0.001), 0.0, 1.0);
	float main_w = 0.050 * taper * smoothstep(0.0, 0.08, r);
	float d1 = fissure(a, r, rays, 1.7, 0.62);
	float d2 = fissure(a, r, rays * 2.0, 9.1, 0.50) + step(r, 0.34) * 9.0;
	float d = min(d1 / 1.0, d2 / 0.55);
	float cone = step(abs(a), half_angle * (0.80 + 0.20 * vnoise(vec2(r * 7.0, seed))));
	float pit = step(r, 0.13 * min(1.0, reach * 3.0) * (0.8 + 0.4 * vnoise(p * 14.0)));
	float ink = max(step(d, main_w + 0.014 * step(0.001, taper)), pit) * cone;
	float hot = max(step(d, main_w * 0.62 * (1.0 - cool)), pit * step(r, 0.10 * (1.0 - cool))) * cone;
	float glow = smoothstep(0.11, 0.0, d - main_w) * taper * cone * (1.0 - cool) * 0.35;
	vec3 lava = mix(color.rgb, core.rgb, smoothstep(0.5, 0.0, r) * (1.0 - cool));
	ALBEDO = mix(mix(color.rgb, INK, ink), lava, hot);
	ALPHA = max(max(ink, hot), glow) * (1.0 - smoothstep(0.65, 1.0, cool)) * step(r, 0.99);
}
