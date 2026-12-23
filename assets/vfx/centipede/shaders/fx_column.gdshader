shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "fx_common.gdshaderinc"
// Vertical burst / god-ray on an open cone. UV.y = 0 top .. 1 bottom.
uniform vec4 color : source_color = vec4(0.302, 1.0, 0.745, 1.0);
uniform vec4 core : source_color = vec4(1.0);
uniform float t = 0.0;
uniform float softness = 0.0;
void fragment() {
	float y = 1.0 - UV.y;
	float n = vnoise(vec2(UV.x * 18.0, y * 2.2 - TIME * 3.5)) * 0.65 + vnoise(vec2(UV.x * 40.0, y * 4.0 - TIME * 6.0)) * 0.35;
	float cut = y * 0.75 + t * 0.85;
	float hard = step(cut, n + 0.18); float hot = step(cut + 0.22, n + 0.12);
	float ray = (1.0 - y) * (0.35 + 0.65 * vnoise(vec2(UV.x * 14.0 + TIME * 0.12, 0.5)));
	ALBEDO = mix(color.rgb, core.rgb, hot * (1.0 - softness));
	ALPHA = mix(hard * (1.0 - t * 0.5), ray * 0.22 * (1.0 - t), softness);
}
