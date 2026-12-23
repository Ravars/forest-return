shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "fx_common.gdshaderinc"
// Expanding torn ring, drawn at final size; `t` runs 0..1.
uniform vec4 color : source_color = vec4(0.30, 1.0, 0.745, 1.0);
uniform vec4 core : source_color = vec4(1.0);
uniform float t = 0.0;
uniform float width = 0.26;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / TAU;
	float e = 1.0 - pow(1.0 - t, 3.0);
	float n = vnoise(vec2(abs(a) * 26.0, r * 3.0 - t * 2.0)) * 0.6 + vnoise(vec2(abs(a) * 70.0, t * 4.0)) * 0.4;
	float front = e * 0.94; float w = width * (1.0 - t * 0.75) * (0.45 + n);
	float band = step(front - w, r) * step(r, front);
	float hot = step(front - w * 0.30, r) * step(r, front);
	float ink = step(front - w - 0.028, r) * step(r, front + 0.022);
	float tear = vnoise(p * 11.0 + 3.7) * 0.6 + vnoise(p * 27.0) * 0.4;
	float fade = 1.0 - smoothstep(0.55, 1.0, t);
	ALBEDO = mix(INK, mix(color.rgb, core.rgb, hot), band);
	ALPHA = max(band, ink * 0.75) * step(tear * 0.95, 1.30 - t * 1.05) * fade * step(r, 0.99);
}
