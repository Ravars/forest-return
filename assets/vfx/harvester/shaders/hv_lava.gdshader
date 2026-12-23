shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "hv_common.gdshaderinc"
// Churning molten metal for the furnace core and flying slag.
uniform float heat = 0.5;
uniform float scale = 5.0;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
	vec2 p = (local_pos.xy + local_pos.zz * vec2(0.7, 0.4)) * scale;
	float n = hv_noise(p + vec2(0.0, -TIME * 1.4)) * 0.6 + hv_noise(p * 2.3 + vec2(TIME * 0.5, -TIME * 2.4)) * 0.4;
	float pulse = 0.05 * sin(TIME * 6.0);
	ALBEDO = fire_ramp(clamp(n * 0.75 + heat * 0.65 + pulse, 0.0, 1.0));
}
