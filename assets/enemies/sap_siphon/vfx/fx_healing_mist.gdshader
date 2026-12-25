shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://assets/vfx/centipede/shaders/fx_common.gdshaderinc"
// Friendly pool of healing sap: petal edge, light drifting inwards and a big plus in the middle.
// It has no hard danger rim on purpose.
uniform vec4 color : source_color = vec4(0.173, 0.949, 0.702, 1.0);
uniform vec4 light : source_color = vec4(0.850, 1.0, 0.940, 1.0);
uniform float grow = 1.0;
uniform float alpha = 1.0;
float plus(vec2 p, float arm, float w) {
	p = abs(p);
	return min(max(p.x - arm, p.y - w), max(p.y - arm, p.x - w));
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / max(grow, 0.01); float r = length(p); float a = atan(p.y, p.x);
	float aa = fwidth(r) * 1.3;
	float edge = 0.90 + 0.07 * abs(cos(a * 4.0 + TIME * 0.25));
	float inside = 1.0 - smoothstep(edge - aa, edge, r);
	float line = smoothstep(edge - 0.055 - aa, edge - 0.055, r) * inside;
	float n = vnoise(p * 3.0 + vec2(TIME * 0.3, -TIME * 0.2)) * 0.6 + vnoise(p * 7.0 - vec2(TIME * 0.4, 0.0)) * 0.4;
	float swirl = smoothstep(0.55, 0.75, 0.5 + 0.5 * sin(a * 4.0 + r * 7.0 + TIME * 2.2 + n * 1.5)) * smoothstep(0.30, 0.55, r);
	float beat = 1.0 + 0.07 * sin(TIME * 4.0);
	float d = plus(p / beat, 0.27, 0.085);
	float sign_in = 1.0 - smoothstep(-aa, aa, d);
	float sign_ink = 1.0 - smoothstep(0.03 - aa, 0.03 + aa, d);
	float body = (0.26 + 0.24 * n + 0.26 * swirl) * inside;
	vec3 c = mix(color.rgb, light.rgb, clamp(swirl * 0.35 + line * 0.75, 0.0, 1.0));
	c = mix(c, INK, sign_ink * 0.8);
	c = mix(c, light.rgb, sign_in);
	ALBEDO = c;
	ALPHA = clamp(max(max(body, line * 0.9), max(sign_ink * 0.65, sign_in * 0.95)), 0.0, 1.0) * alpha;
}
