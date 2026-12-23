shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "hv_common.gdshaderinc"
// Flat fan of fire. UV.x runs along the jet (0 = nozzle), UV.y across it.
uniform float power = 0.0;
uniform float reach = 1.0;
uniform float layer = 0.0;
void fragment() {
	float x = UV.x / max(reach, 0.05); float side = abs(UV.y * 2.0 - 1.0);
	vec2 q = vec2(UV.x * 5.0 - TIME * 7.5, UV.y * 4.5 + layer * 7.0);
	float n = hv_noise(q) * 0.6 + hv_noise(q * 2.1 + vec2(-TIME * 3.0, 0.0)) * 0.4;
	float body = (1.0 - side * side) * 1.15 - x * x * 0.62;
	float h = body + (n - 0.5) * 0.95 - (1.0 - power) * 1.4;
	h *= 1.0 - smoothstep(0.86, 1.0, x);
	ALBEDO = fire_ramp(clamp(h * 0.9 + 0.22, 0.0, 1.0));
	ALPHA = smoothstep(0.10, 0.16, h) * 0.92;
}
