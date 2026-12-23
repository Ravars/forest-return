shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "hv_common.gdshaderinc"
// Slag pool on a unit quad: white-hot when fresh, crusting over as `cooling` rises.
uniform float grow = 1.0;
uniform float cooling = 0.0;
uniform float alpha = 1.0;
uniform float seed = 0.0;
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / max(grow, 0.01); float r = length(p); float a = atan(p.y, p.x);
	float d = r + sin(a * 4.0 + seed) * 0.022 + sin(a * 9.0 + seed * 2.0) * 0.014;
	float aa = fwidth(r) * 1.3;
	float inside = 1.0 - smoothstep(0.96 - aa, 0.96, d);
	float fill = 1.0 - smoothstep(0.90 - aa, 0.90, d);
	vec2 q = p * 3.2 + vec2(seed);
	float n = hv_noise(q + vec2(TIME * 0.22, -TIME * 0.16)) * 0.62 + hv_noise(q * 2.4 - vec2(TIME * 0.3)) * 0.38;
	// Bright cracks between plates of crust.
	float cracks = 1.0 - smoothstep(0.0, 0.11, abs(n - 0.5));
	float h = mix(0.45 + n * 0.55, 0.12 + cracks * 0.62, cooling) + (0.18 - 0.16 * cooling) * smoothstep(0.72, 0.9, d);
	ALBEDO = mix(INK, fire_ramp(clamp(h, 0.0, 1.0)), fill);
	ALPHA = inside * alpha;
}
