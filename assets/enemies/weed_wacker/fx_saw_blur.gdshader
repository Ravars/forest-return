shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Motion blur of the spinning saw on a flat square: torn streaks over the disc, a hot rim, and the ring of the cutting line.
uniform vec4 color : source_color = vec4(1.0, 0.68, 0.20, 1.0);
uniform float strength = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	float run = fract(a * 3.0 + TIME * 7.0 + r * 0.35);
	float torn = vnoise(vec2(r * 22.0, run * 5.0));
	float disc = step(0.24, r) * step(r, 0.66) * step(0.46, torn * 0.6 + run * 0.5) * 0.55;
	float rim = smoothstep(0.60, 0.645, r) * step(r, 0.685);
	float line = step(0.90, r) * step(r, 0.965) * step(0.30, run);
	float heat = max(rim, line * run);
	ALBEDO = mix(mix(color.rgb, vec3(0.86, 0.80, 0.70), disc * (1.0 - heat)), vec3(1.0, 0.95, 0.80), rim * run);
	ALPHA = clamp(max(disc, max(rim * (0.45 + 0.55 * run), line * run * 0.85)), 0.0, 1.0) * strength;
}
